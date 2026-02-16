import SwiftUI

struct SettingsView: View {
    @AppStorage("calculationMethod") private var storedMethod: String = CalculationMethod.ISNA.rawValue
    @AppStorage("useManualLocation") private var useManualLocation = false
    @AppStorage("manualLatitude")    private var manualLatitude    = 0.0
    @AppStorage("manualLongitude")   private var manualLongitude   = 0.0
    @AppStorage("showHanafiAsr")     private var showHanafiAsr     = true

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            Form {
                Section("Calculation Method") {
                    Picker("Method", selection: $storedMethod) {
                        ForEach(CalculationMethod.allCases) { method in
                            Text(method.rawValue).tag(method.rawValue)
                        }
                    }
                    .pickerStyle(.inline)
                }

                Section("Prayer Display") {
                    Toggle(isOn: $showHanafiAsr) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Show Hanafi Asr")
                            Text("Displays a second Asr row using the Hanafi shadow factor (2×)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section("Location") {
                    Toggle("Use Manual Location", isOn: $useManualLocation)

                    if useManualLocation {
                        HStack {
                            Text("Latitude")
                            Spacer()
                            TextField("e.g. 41.85", value: $manualLatitude, format: .number)
                                .keyboardType(.numbersAndPunctuation)
                                .multilineTextAlignment(.trailing)
                                .frame(maxWidth: 120)
                        }
                        HStack {
                            Text("Longitude")
                            Spacer()
                            TextField("e.g. -87.65", value: $manualLongitude, format: .number)
                                .keyboardType(.numbersAndPunctuation)
                                .multilineTextAlignment(.trailing)
                                .frame(maxWidth: 120)
                        }
                    }
                }

                Section("About") {
                    LabeledContent("Version", value: "1.0")
                    LabeledContent("Prayer Times", value: "Based on astronomical calculation")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    SettingsView()
}
