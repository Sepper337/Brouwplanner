import SwiftUI

@MainActor
struct CustomIngredientEditorView: View {
    @ObservedObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var category: CustomIngredientCategory
    @State private var values: [CustomIngredientPropertyKey: String]

    private let ingredientID: UUID
    private let createdAt: Date
    private let isEditing: Bool

    init(ingredient: CustomIngredient?, model: AppModel) {
        self.model = model
        ingredientID = ingredient?.id ?? UUID()
        createdAt = ingredient?.createdAt ?? Date()
        isEditing = ingredient != nil
        let initialCategory = ingredient?.category ?? .malt
        _name = State(initialValue: ingredient?.name ?? "")
        _category = State(initialValue: initialCategory)
        _values = State(initialValue: ingredient?.propertyValues ?? Dictionary(
            uniqueKeysWithValues: initialCategory.propertyKeys.map { ($0, "") }
        ))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    BrewCard {
                        BrewSectionHeader(
                            isEditing ? "Wijzig je ingrediënt" : "Nieuw eigen ingrediënt",
                            subtitle: "Eigenschappen worden lokaal bewaard",
                            systemImage: "leaf.fill",
                            color: BrewTheme.green
                        )
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }

                Section("Ingrediënt") {
                    TextField("Naam", text: $name)
                        .textInputAutocapitalization(.sentences)
                    Picker("Categorie", selection: categoryBinding) {
                        ForEach(CustomIngredientCategory.allCases) { category in
                            Text(category.title).tag(category)
                        }
                    }
                    .pickerStyle(.menu)
                }

                Section {
                    ForEach(category.propertyKeys, id: \.self) { key in
                        propertyEditor(for: key)
                    }
                } header: {
                    Text("Eigenschappen")
                } footer: {
                    Text("Velden met * zijn verplicht. Gebruik een komma of punt voor decimalen.")
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                }

                Section {
                    Text("De eigenschappen worden lokaal bewaard en bij keuze naar een recept gekopieerd. Bestaande recepten veranderen niet automatisch wanneer je dit ingrediënt later wijzigt.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .brewScrollBackground()
            .brewContentFrame(maxWidth: BrewLayout.formContentWidth)
            .scrollDismissesKeyboard(.interactively)
            .keyboardDoneToolbar()
            .navigationTitle(isEditing ? "Wijzig ingrediënt" : "Nieuw ingrediënt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Annuleer") {
                        model.validationMessage = nil
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Bewaar") {
                        if model.saveCustomIngredient(draft) {
                            dismiss()
                        }
                    }
                    .disabled(draft.validationError != nil)
                }
            }
            .onAppear {
                model.validationMessage = nil
            }
        }
    }

    private var draft: CustomIngredient {
        CustomIngredient(
            id: ingredientID,
            createdAt: createdAt,
            name: name,
            category: category,
            values: values
        )
    }

    private var errorMessage: String? {
        draft.validationError ?? model.validationMessage
    }

    private var categoryBinding: Binding<CustomIngredientCategory> {
        Binding(
            get: { category },
            set: { newCategory in
                category = newCategory
                values = Dictionary(uniqueKeysWithValues: newCategory.propertyKeys.map { key in
                    (key, values[key] ?? "")
                })
            }
        )
    }

    private func valueBinding(for key: CustomIngredientPropertyKey) -> Binding<String> {
        Binding(
            get: { values[key] ?? "" },
            set: { values[key] = $0 }
        )
    }

    private func label(for key: CustomIngredientPropertyKey) -> String {
        category.requiredPropertyKeys.contains(key) ? "\(key.label) *" : key.label
    }

    @ViewBuilder
    private func propertyEditor(for key: CustomIngredientPropertyKey) -> some View {
        let options = key.options(for: category)
        if !options.isEmpty {
            Picker(label(for: key), selection: valueBinding(for: key)) {
                ForEach(options) { option in
                    Text(option.title).tag(option.value)
                }
            }
            .pickerStyle(.menu)
        } else if key.isMultiline {
            VStack(alignment: .leading, spacing: 6) {
                Text(label(for: key))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextField(key.placeholder, text: valueBinding(for: key), axis: .vertical)
                    .lineLimit(3...6)
                    .textInputAutocapitalization(.sentences)
            }
        } else {
            LabeledContent(label(for: key)) {
                TextField(key.placeholder, text: valueBinding(for: key))
                    .keyboardType(key.isNumeric ? .numbersAndPunctuation : .default)
                    .multilineTextAlignment(.trailing)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(key.isNumeric ? .never : .sentences)
                    .frame(minWidth: 120)
            }
        }
    }
}
