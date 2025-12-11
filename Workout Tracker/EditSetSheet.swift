import SwiftUI
import SwiftData

struct EditSetSheet: View {
    @Bindable var set: SetRecord

    @Binding var weight: String
    @Binding var reps: String

    var onSave: () -> Void
    var onCancel: () -> Void

    private var canSave: Bool {
        Double(weight) != nil && Int(reps) != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Edit Set \(set.setIndex)") {
                    HStack {
                        TextField("Weight", text: $weight)
                            .keyboardType(.decimalPad)
                        Text("lb")
                    }
                    HStack {
                        TextField("Reps", text: $reps)
                            .keyboardType(.numberPad)
                        Text("reps")
                    }
                }
            }
            .navigationTitle("Edit Set")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        onCancel()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }
}

