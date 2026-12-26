import AVFoundation
import Foundation

final class AudioEngineController: ObservableObject {
    @Published private(set) var routeSnapshot = AudioRouteSnapshot(
        outputName: "Unknown",
        inputName: "Unknown",
        sampleRate: 44_100,
        isExternalOutput: false
    )

    let engine = AVAudioEngine()
    let mainMixer = AVAudioMixerNode()

    private var interruptionObserver: NSObjectProtocol?
    private var routeObserver: NSObjectProtocol?
    private weak var connectedInstrumentRoot: AVAudioNode?

    init() {
        engine.attach(mainMixer)
        engine.connect(mainMixer, to: engine.outputNode, format: nil)
    }

    /// Keeps the engine running and connects `node` before a sound-bank load.
    /// Loading an `AVAudioUnitSampler` that is not attached to a running engine
    /// aborts in CoreAudio `DlsCollection` (EXC_BREAKPOINT) on the iOS Simulator
    /// instead of throwing. Successful loads still use the same bank and program.
    func attachAndConnect(_ node: AVAudioNode, to output: AVAudioNode, format: AVAudioFormat? = nil) throws {
        if !engine.isRunning {
            try start()
        }
        if !engine.attachedNodes.contains(output) {
            engine.attach(output)
        }
        if !engine.attachedNodes.contains(node) {
            engine.attach(node)
        }
        let outputs = engine.outputConnectionPoints(for: node, outputBus: 0)
        let connectedToOutput = outputs.contains(where: { $0.node === output })
        if connectedToOutput, let format {
            let current = node.outputFormat(forBus: 0)
            if current.channelCount != format.channelCount || current.sampleRate != format.sampleRate {
                engine.disconnectNodeOutput(node)
                engine.connect(node, to: output, format: format)
            }
        } else if !connectedToOutput {
            engine.connect(node, to: output, format: format)
        }
    }

    /// First `loadSoundBankInstrument` runs only after the sampler is attached to a
    /// running engine, which avoids a Simulator abort in CoreAudio `DlsCollection`.
    func loadSoundBankInstrument(
        on sampler: AVAudioUnitSampler,
        at bankURL: URL,
        program: UInt8,
        bankMSB: UInt8,
        bankLSB: UInt8
    ) throws {
        if !engine.isRunning {
            try start()
        }
        try sampler.loadSoundBankInstrument(
            at: bankURL,
            program: program,
            bankMSB: bankMSB,
            bankLSB: bankLSB
        )
    }

    /// Reloads a bank while the engine is stopped and the sampler stays attached.
    /// This is the load that actually applies the requested program.
    func reloadSoundBankInstrument(
        on sampler: AVAudioUnitSampler,
        at bankURL: URL,
        program: UInt8,
        bankMSB: UInt8,
        bankLSB: UInt8
    ) throws {
        try sampler.loadSoundBankInstrument(
            at: bankURL,
            program: program,
            bankMSB: bankMSB,
            bankLSB: bankLSB
        )
    }

    /// A running load can leave every program sounding the same, and a later
    /// engine stop/start restores that default. Reloading the same bank and
    /// program after the graph is settled, while each sampler stays attached,
    /// applies the requested program, then the engine restarts.
    func applySoundBankInstruments(_ reload: () throws -> Void) throws {
        engine.stop()
        do {
            try reload()
        } catch {
            try? start()
            throw error
        }
        try start()
    }

    func start() throws {
        try configurePerformanceSession()

        guard !engine.isRunning else {
            refreshRouteSnapshot()
            return
        }
        engine.prepare()
        try engine.start()
        refreshRouteSnapshot()
    }

    func configurePerformanceSession() throws {
        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .default, options: [])
        try session.setPreferredSampleRate(44_100)
        try session.setPreferredIOBufferDuration(0.0029)
        try session.setActive(true)
        #endif
    }

    func stop() {
        engine.stop()
    }

    func setMasterVolume(_ volume: Float) {
        mainMixer.outputVolume = max(0, min(1, volume))
    }

    func attach(node: AVAudioNode) {
        if !engine.attachedNodes.contains(node) {
            engine.attach(node)
            engine.connect(node, to: mainMixer, format: nil)
        }
    }

    func detach(node: AVAudioNode) {
        if engine.attachedNodes.contains(node) {
            engine.disconnectNodeOutput(node)
            engine.detach(node)
        }
    }

    func mutateGraph(_ mutation: () throws -> Void) throws {
        let wasRunning = engine.isRunning
        if wasRunning { engine.stop() }
        try mutation()
        engine.prepare()
        if wasRunning { try engine.start() }
    }

    func connectInstrument(_ node: AVAudioNode) throws {
        try mutateGraph {
            if let connectedInstrumentRoot,
               connectedInstrumentRoot !== node,
               engine.attachedNodes.contains(connectedInstrumentRoot) {
                engine.disconnectNodeOutput(connectedInstrumentRoot)
            }

            if !engine.attachedNodes.contains(node) {
                engine.attach(node)
            }

            let outputs = engine.outputConnectionPoints(for: node, outputBus: 0)
            if !outputs.contains(where: { $0.node === mainMixer }) {
                engine.connect(node, to: mainMixer, format: nil)
            }

            connectedInstrumentRoot = node
        }
    }

    func installObservers(onInterruption: @escaping () -> Void, onRouteChange: @escaping () -> Void) {
        #if os(iOS)
        let center = NotificationCenter.default
        interruptionObserver = center.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { notification in
            guard
                let info = notification.userInfo,
                let typeValue = info[AVAudioSessionInterruptionTypeKey] as? UInt,
                let type = AVAudioSession.InterruptionType(rawValue: typeValue),
                type == .ended
            else { return }
            onInterruption()
        }

        routeObserver = center.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: nil,
            queue: .main
        ) { _ in onRouteChange() }
        #endif
    }

    func refreshRouteSnapshot() {
        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        let outputs = session.currentRoute.outputs.map(\.portName).joined(separator: ", ")
        let inputs = session.currentRoute.inputs.map(\.portName).joined(separator: ", ")
        let external = session.currentRoute.outputs.contains {
            $0.portType == .usbAudio || $0.portType == .headphones || $0.portType == .bluetoothA2DP
        }
        let snapshot = AudioRouteSnapshot(
            outputName: outputs.isEmpty ? "None" : outputs,
            inputName: inputs.isEmpty ? "Built-in Mic" : inputs,
            sampleRate: session.sampleRate,
            isExternalOutput: external
        )
        #else
        let snapshot = AudioRouteSnapshot(
            outputName: "Mac",
            inputName: "Mac",
            sampleRate: engine.outputNode.outputFormat(forBus: 0).sampleRate,
            isExternalOutput: false
        )
        #endif
        if Thread.isMainThread {
            routeSnapshot = snapshot
        } else {
            DispatchQueue.main.async { [weak self] in
                self?.routeSnapshot = snapshot
            }
        }
    }
}
