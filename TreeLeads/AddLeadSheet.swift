import SwiftUI
import UIKit
import PhotosUI

struct AddLeadSheet: View {
    @Binding var address: String
    @Binding var notes: String
    @Binding var photo: UIImage?
    @Binding var priceText: String
    let isLookingUp: Bool
    let onAdd: () -> Void
    let onCancel: () -> Void

    @FocusState private var notesFocused: Bool
    @State private var showNoteOptions = false
    /// Separate from `notesFocused` on purpose: @FocusState cannot focus a view
    /// that isn't on screen yet, so "Other…" has to reveal the field first and
    /// focus it a beat later.
    @State private var typingNote = false
    @State private var showSourceChoice = false
    @State private var showCamera = false
    @State private var showLibrary = false
    @State private var libraryItem: PhotosPickerItem?

    /// Adds to what's already there rather than overwriting it, so he can stack
    /// "Dead Spruce(s)" with a typed "backyard, near the shed".
    private func appendNote(_ option: String) {
        let current = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        notes = current.isEmpty ? option : "\(current), \(option)"
    }

    private var canAdd: Bool {
        !address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        TextField("Looking up address…", text: $address, axis: .vertical)
                            .font(Brand.font(17, .regular))
                            .textInputAutocapitalization(.words)
                        if isLookingUp {
                            ProgressView().tint(Brand.green)
                        }
                    }
                } header: {
                    sectionTitle("Address")
                } footer: {
                    Text("Reverse geocoding snaps to the nearest known address — correct it if it grabbed the neighbor.")
                        .font(Brand.font(12, .regular))
                }

                Section {
                    // Empty and untouched: a tap offers the standard notes.
                    // Anything else: an ordinary editable field.
                    if notes.isEmpty && !typingNote {
                        Button {
                            showNoteOptions = true
                        } label: {
                            HStack {
                                Text("Tap to choose or type a note")
                                    .font(Brand.font(17, .regular))
                                    .foregroundStyle(Brand.slate.opacity(0.5))
                                Spacer()
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Brand.green)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    } else {
                        TextField("Note", text: $notes, axis: .vertical)
                            .font(Brand.font(17, .regular))
                            .focused($notesFocused)
                            .submitLabel(.done)
                            .onAppear {
                                guard typingNote else { return }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                    notesFocused = true
                                }
                            }
                    }
                                } header: {
                    sectionTitle("Notes")
                }

                Section {
                    HStack(spacing: 6) {
                        Text("$")
                            .font(Brand.font(17, .regular))
                            .foregroundStyle(Brand.slate)
                        TextField("0", text: $priceText)
                            .font(Brand.font(17, .regular))
                            .keyboardType(.decimalPad)
                    }
                } header: {
                    sectionTitle("Job Price (optional)")
                }

                Section {
                    photoRow
                } header: {
                    sectionTitle("Photo (optional)")
                }

                Section {
                    Button(action: onAdd) {
                        Text("Add to list")
                            .brandHeading(16)
                            .foregroundStyle(canAdd ? Brand.charcoal : .white.opacity(0.6))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(canAdd ? Brand.green : Color.gray.opacity(0.5),
                                        in: RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                    .disabled(!canAdd)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }
            }
            .navigationTitle("New Lead")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Brand.charcoal, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel", action: onCancel)
                        .font(Brand.font(16, .medium))
                        .tint(Brand.green)
                }
            }
            .confirmationDialog("Standard notes",
                                isPresented: $showNoteOptions,
                                titleVisibility: .visible) {
                ForEach(Brand.standardNotes, id: \.self) { option in
                    Button(option) { appendNote(option) }
                }
                Button("Other\u{2026}") { typingNote = true }
                Button("Cancel", role: .cancel) {}
            }
            .confirmationDialog("Add a photo", isPresented: $showSourceChoice, titleVisibility: .visible) {
                if CameraPicker.isAvailable {
                    Button("Take Photo") { showCamera = true }
                }
                Button("Choose from Library") { showLibrary = true }
                Button("Cancel", role: .cancel) {}
            }
            .fullScreenCover(isPresented: $showCamera) {
                CameraPicker(onPick: { photo = $0 }, onFinish: { showCamera = false })
                    .ignoresSafeArea()
            }
            .photosPicker(isPresented: $showLibrary, selection: $libraryItem, matching: .images)
            .onChange(of: libraryItem) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        photo = image
                    }
                    libraryItem = nil
                }
            }
        }
    }

    @ViewBuilder
    private var photoRow: some View {
        if let photo {
            HStack(spacing: 12) {
                Image(uiImage: photo)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 76, height: 76)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Brand.green, lineWidth: 2))

                VStack(alignment: .leading, spacing: 8) {
                    Button("Replace") { showSourceChoice = true }
                        .font(Brand.font(15, .medium))
                        .tint(Brand.green)
                    Button("Remove", role: .destructive) { self.photo = nil }
                        .font(Brand.font(15, .medium))
                }
                Spacer()
            }
            .padding(.vertical, 4)
        } else {
            Button {
                showSourceChoice = true
            } label: {
                Label(CameraPicker.isAvailable ? "Take a photo of the house" : "Choose a photo",
                      systemImage: "camera.fill")
                    .font(Brand.font(16, .medium))
                    .foregroundStyle(Brand.green)
            }
        }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(Brand.font(12, .semibold))
            .textCase(.uppercase)
            .tracking(1)
            .foregroundStyle(Brand.green)
    }
}
