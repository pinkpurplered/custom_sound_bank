import Foundation

/// Extra built-in layered instruments and alternate banks. Uses the same bundled soundfonts as the main catalog.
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
                LayerSpec(padID: "strings_synth", volume: 0.7),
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
                LayerSpec(padID: "synth_pad_halo", volume: 0.55),
                LayerSpec(padID: "bass_finger", volume: 0.6),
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
                LayerSpec(padID: "strings_ensemble", volume: 0.65),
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
            id: "pro_gig_edm_drop",
            displayName: "EDM Drop Stack",
            category: .synthLead,
            gmProgram: 0,
            layers: [
                LayerSpec(padID: "synth_lead_square", volume: 1.0),
                LayerSpec(padID: "synth_pad_metallic", volume: 0.65),
                LayerSpec(padID: "bass_pick", volume: 0.8),
            ],
            isProOnly: true
        ),
    ]

    static func pad(withID id: String) -> BundledPad? {
        pads.first { $0.id == id }
    }
}