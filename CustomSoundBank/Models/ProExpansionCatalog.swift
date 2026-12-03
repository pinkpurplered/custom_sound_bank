import Foundation

/// Pro-only layered instruments and gig live-set presets. Uses the same bundled soundfonts as the free catalog.
enum ProExpansionCatalog {
    static let pads: [BundledPad] = [
        // Gig stacks — performance-ready layers (Pro only)
        BundledPad(
            id: "pro_gig_worship_keys",
            displayName: "Worship Keys Stack",
            category: .piano,
            gmProgram: 0,
            layers: [
                LayerSpec(padID: "piano_epiano", volume: 1.0),
                LayerSpec(padID: "strings_ensemble", volume: 0.55),
                LayerSpec(padID: "synth_pad_warm", volume: 0.35),
            ],
            isProOnly: true
        ),
        BundledPad(
            id: "pro_gig_cinema_strings",
            displayName: "Cinema Strings",
            category: .strings,
            gmProgram: 0,
            layers: [
                LayerSpec(padID: "strings_ensemble", volume: 1.0),
                LayerSpec(padID: "strings_ensemble2", volume: 0.7),
                LayerSpec(padID: "choir_aahs", volume: 0.4),
            ],
            isProOnly: true
        ),
        BundledPad(
            id: "pro_gig_jazz_combo",
            displayName: "Jazz Combo",
            category: .piano,
            gmProgram: 0,
            layers: [
                LayerSpec(padID: "piano_electric_grand", volume: 1.0),
                LayerSpec(padID: "wood_alto_sax", volume: 0.75, vibratoProfile: .woodwind),
                LayerSpec(padID: "bass_finger", volume: 0.5),
            ],
            isProOnly: true
        ),
        BundledPad(
            id: "pro_gig_rock_organ_stack",
            displayName: "Rock Organ Stack",
            category: .organ,
            gmProgram: 0,
            layers: [
                LayerSpec(padID: "organ_hammond_rock", volume: 1.0),
                LayerSpec(padID: "guitar_distortion", volume: 0.45),
                LayerSpec(padID: "brass_section", volume: 0.35),
            ],
            isProOnly: true
        ),
        BundledPad(
            id: "pro_gig_synthwave",
            displayName: "Synthwave Lead",
            category: .synthLead,
            gmProgram: 0,
            layers: [
                LayerSpec(padID: "synth_lead_saw", volume: 1.0),
                LayerSpec(padID: "synth_pad_sweep", volume: 0.55),
                LayerSpec(padID: "bass_synth", volume: 0.6),
            ],
            isProOnly: true
        ),
        BundledPad(
            id: "pro_gig_acoustic_session",
            displayName: "Acoustic Session",
            category: .guitar,
            gmProgram: 0,
            layers: [
                LayerSpec(padID: "guitar_steel", volume: 1.0),
                LayerSpec(padID: "strings_harp", volume: 0.45),
                LayerSpec(padID: "wood_flute", volume: 0.3),
            ],
            isProOnly: true
        ),
        BundledPad(
            id: "pro_gig_epic_brass",
            displayName: "Epic Brass",
            category: .brass,
            gmProgram: 0,
            layers: [
                LayerSpec(padID: "brass_section", volume: 1.0),
                LayerSpec(padID: "brass_french_horn", volume: 0.65),
                LayerSpec(padID: "perc_taiko", volume: 0.4),
            ],
            isProOnly: true
        ),
        BundledPad(
            id: "pro_gig_lounge_piano",
            displayName: "Lounge Piano",
            category: .piano,
            gmProgram: 0,
            layers: [
                LayerSpec(padID: "piano_grand", volume: 1.0),
                LayerSpec(padID: "guitar_jazz", volume: 0.5),
                LayerSpec(padID: "musicbox_vibraphone", volume: 0.35, toneProfile: .softShimmer),
            ],
            isProOnly: true
        ),
        BundledPad(
            id: "pro_gig_ethnic_fusion",
            displayName: "World Fusion",
            category: .ethnic,
            gmProgram: 0,
            layers: [
                LayerSpec(padID: "ethnic_koto", volume: 1.0),
                LayerSpec(padID: "ethnic_shamisen", volume: 0.6),
                LayerSpec(padID: "synth_pad_halo", volume: 0.35),
            ],
            isProOnly: true
        ),
        BundledPad(
            id: "pro_gig_choir_pad",
            displayName: "Heavenly Choir Pad",
            category: .choir,
            gmProgram: 0,
            layers: [
                LayerSpec(padID: "choir_aahs", volume: 1.0),
                LayerSpec(padID: "synth_pad_choir", volume: 0.75),
                LayerSpec(padID: "musicbox_celesta", volume: 0.3),
            ],
            isProOnly: true
        ),
        BundledPad(
            id: "pro_gig_pop_ballad",
            displayName: "Pop Ballad",
            category: .piano,
            gmProgram: 0,
            layers: [
                LayerSpec(padID: "piano_bright", volume: 1.0),
                LayerSpec(padID: "strings_ensemble2", volume: 0.65),
                LayerSpec(padID: "synth_pad_warm", volume: 0.3),
            ],
            isProOnly: true
        ),
        BundledPad(
            id: "pro_gig_funk_stack",
            displayName: "Funk Stack",
            category: .bass,
            gmProgram: 0,
            layers: [
                LayerSpec(padID: "bass_slap", volume: 1.0),
                LayerSpec(padID: "organ_percussive", volume: 0.7),
                LayerSpec(padID: "brass_trumpet", volume: 0.55),
            ],
            isProOnly: true
        ),
        // Single-instrument Pro color variants (new timbres via alternate banks)
        BundledPad(
            id: "pro_piano_ballad_grand",
            displayName: "Ballad Grand",
            category: .piano,
            gmProgram: 0,
            soundFontFileName: "YDP-GrandPiano",
            isProOnly: true
        ),
        BundledPad(
            id: "pro_organ_cathedral",
            displayName: "Cathedral Pipe",
            category: .organ,
            gmProgram: 0,
            soundFontFileName: "FreePats-PipeOrgan",
            isProOnly: true
        ),
        BundledPad(
            id: "pro_gig_edm_drop",
            displayName: "EDM Drop Stack",
            category: .synthLead,
            gmProgram: 0,
            layers: [
                LayerSpec(padID: "synth_lead_square", volume: 1.0),
                LayerSpec(padID: "synth_pad_metallic", volume: 0.65),
                LayerSpec(padID: "bass_synth2", volume: 0.8),
            ],
            isProOnly: true
        ),
        BundledPad(
            id: "pro_gig_celtic_air",
            displayName: "Celtic Air",
            category: .ethnic,
            gmProgram: 0,
            layers: [
                LayerSpec(padID: "ethnic_fiddle", volume: 1.0),
                LayerSpec(padID: "ethnic_bagpipe", volume: 0.5),
                LayerSpec(padID: "wood_pan_flute", volume: 0.4),
            ],
            isProOnly: true
        ),
    ]

    /// Pre-built live sets a Pro user can import from the Samples tab.
    static let gigPresets: [GigPresetTemplate] = [
        GigPresetTemplate(
            id: "gig_worship_sunday",
            name: "Worship Sunday",
            subtitle: "Keys, pad, and strings for contemporary worship",
            favoritePadIDs: [
                "pro_gig_worship_keys",
                "pro_gig_choir_pad",
                "organ_church",
                "strings_ensemble",
                "piano_grand",
            ],
            selectedPadID: "pro_gig_worship_keys"
        ),
        GigPresetTemplate(
            id: "gig_jazz_trio",
            name: "Jazz Trio",
            subtitle: "Electric piano, sax, and walking bass",
            favoritePadIDs: [
                "pro_gig_jazz_combo",
                "guitar_jazz",
                "bass_finger",
                "wood_alto_sax",
            ],
            selectedPadID: "pro_gig_jazz_combo"
        ),
        GigPresetTemplate(
            id: "gig_synthwave_night",
            name: "Synthwave Night",
            subtitle: "Retro lead, sweep pad, and synth bass",
            favoritePadIDs: [
                "pro_gig_synthwave",
                "pro_gig_edm_drop",
                "synth_lead_saw",
                "synth_pad_sweep",
            ],
            selectedPadID: "pro_gig_synthwave"
        ),
        GigPresetTemplate(
            id: "gig_acoustic_coffeehouse",
            name: "Acoustic Coffeehouse",
            subtitle: "Steel guitar, harp, and flute layers",
            favoritePadIDs: [
                "pro_gig_acoustic_session",
                "guitar_nylon",
                "piano_grand",
                "strings_harp",
            ],
            selectedPadID: "pro_gig_acoustic_session"
        ),
        GigPresetTemplate(
            id: "gig_cinematic_score",
            name: "Cinematic Score",
            subtitle: "Strings, brass, and choir for film cues",
            favoritePadIDs: [
                "pro_gig_cinema_strings",
                "pro_gig_epic_brass",
                "choir_aahs",
                "strings_cello",
            ],
            selectedPadID: "pro_gig_cinema_strings"
        ),
        GigPresetTemplate(
            id: "gig_rock_keys",
            name: "Rock Keys",
            subtitle: "Hammond, distorted guitar, and brass stabs",
            favoritePadIDs: [
                "pro_gig_rock_organ_stack",
                "organ_hammond_rock",
                "guitar_overdrive",
                "brass_section",
            ],
            selectedPadID: "pro_gig_rock_organ_stack"
        ),
    ]

    static func pad(withID id: String) -> BundledPad? {
        pads.first { $0.id == id }
    }

    static func gigPreset(withID id: String) -> GigPresetTemplate? {
        gigPresets.first { $0.id == id }
    }
}

struct GigPresetTemplate: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let subtitle: String
    let favoritePadIDs: [String]
    let selectedPadID: String

    func makeLiveSet() -> LiveSet {
        LiveSet(
            name: name,
            favoriteBundledPadIDs: favoritePadIDs,
            selectedBundledPadID: selectedPadID
        )
    }

    /// Resolves pad IDs to pads that exist in the combined catalog (free + optional Pro).
    func resolvedFavoritePads(proUnlocked: Bool) -> [BundledPad] {
        favoritePadIDs.compactMap { padID in
            BundledPad.pad(withID: padID, proUnlocked: proUnlocked)
        }
    }
}