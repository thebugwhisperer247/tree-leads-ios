import SwiftUI

struct LeadListSheet: View {
    @ObservedObject var store: LeadStore
    let onSelect: (Lead) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var share: SharePayload?
    @State private var exportError: String?

    var body: some View {
        NavigationStack {
            Group {
                if store.leads.isEmpty {
                    ContentUnavailableView {
                        Label("No leads yet", systemImage: "tree.fill")
                            .foregroundStyle(Brand.leadRed)
                    } description: {
                        Text("Tap a house on the map to log it.")
                            .font(Brand.font(15, .regular))
                    }
                } else {
                    List {
                        ForEach(store.leads) { lead in
                            Button {
                                onSelect(lead)
                                dismiss()
                            } label: {
                                row(for: lead)
                            }
                            .buttonStyle(.plain)
                        }
                        .onDelete { store.delete(at: $0) }
                    }
                    .listStyle(.plain)
                }
            }
            .safeAreaInset(edge: .bottom) { exportBar }
            .navigationTitle("Leads")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Brand.charcoal, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                        .font(Brand.font(16, .medium))
                        .tint(Brand.green)
                }
            }
            .sheet(item: $share) { ShareSheet(urls: $0.urls) }
            .alert("Export failed",
                   isPresented: Binding(get: { exportError != nil },
                                        set: { if !$0 { exportError = nil } })) {
                Button("OK", role: .cancel) { exportError = nil }
            } message: {
                Text(exportError ?? "")
            }
        }
    }

    private var exportBar: some View {
        VStack(spacing: 0) {
            Rectangle().fill(Brand.green).frame(height: 3)
            Button {
                export()
            } label: {
                Label("Export to Excel", systemImage: "square.and.arrow.up")
                    .brandHeading(15)
                    .foregroundStyle(store.leads.isEmpty ? .white.opacity(0.4) : Brand.charcoal)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(store.leads.isEmpty ? Color.gray.opacity(0.4) : Brand.green)
            }
            .buttonStyle(.plain)
            .disabled(store.leads.isEmpty)
        }
        .background(Brand.charcoal)
    }

    private func row(for lead: Lead) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Rectangle()
                .fill(Brand.leadRed)
                .frame(width: 3)
                .clipShape(Capsule())

            if let name = lead.photoFileName, let image = PhotoStore.load(name) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 52, height: 52)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(lead.address)
                    .font(Brand.font(16, .semibold))
                    .foregroundStyle(Brand.charcoal)
                if !lead.notes.isEmpty {
                    Text(lead.notes)
                        .font(Brand.font(14, .regular))
                        .foregroundStyle(Brand.slate)
                }
                HStack(spacing: 8) {
                    Text(lead.addedAt, format: .dateTime.month().day().year())
                        .font(Brand.font(12, .regular))
                        .foregroundStyle(Brand.slate.opacity(0.7))
                    if let price = lead.jobPrice {
                        Text(price, format: .currency(code: "USD").precision(.fractionLength(0)))
                            .font(Brand.font(12, .semibold))
                            .foregroundStyle(Brand.greenDark)
                    }
                }
            }
        }
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    private func export() {
        do {
            share = SharePayload(urls: try LeadExport.writeWorkbook(store.leads).all)
        } catch {
            exportError = error.localizedDescription
        }
    }
}
