import SwiftUI

struct FrequencyPicker: View {
    @Binding var selection: RotationFrequency

    var body: some View {
        Picker("Rotation", selection: $selection) {
            ForEach(RotationFrequency.allCases) { frequency in
                Text(frequency.title).tag(frequency)
            }
        }
    }
}

