//
//  CamerasView.swift
//  Speariphone
//
//  Live California dive/surf camera directory. Scripps PIERVIZ is the
//  hero card up top. Opens in-app via SFSafariViewController so the
//  stream stays embedded.
//

import SwiftUI
import SafariServices

struct CamerasView: View {
    @State private var query: String = ""
    @State private var activeURL: IdentifiedURL?

    private var grouped: [(region: String, cams: [LiveCamera])] {
        let filtered = query.isEmpty
            ? Cameras.all
            : Cameras.all.filter {
                $0.name.localizedCaseInsensitiveContains(query)
                    || $0.region.localizedCaseInsensitiveContains(query)
                    || $0.provider.localizedCaseInsensitiveContains(query)
            }
        // Preserve Cameras.regions ordering.
        let order = Cameras.regions
        var buckets: [String: [LiveCamera]] = [:]
        for c in filtered { buckets[c.region, default: []].append(c) }
        return order.compactMap { r in
            guard let list = buckets[r], !list.isEmpty else { return nil }
            return (r, list)
        }
    }

    var body: some View {
        List {
            if query.isEmpty, let hero = Cameras.featured.first {
                Section {
                    Button {
                        activeURL = IdentifiedURL(url: URL(string: hero.url)!)
                    } label: {
                        heroCard(hero)
                    }
                    .buttonStyle(.plain)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }
            }

            ForEach(grouped, id: \.region) { group in
                Section(group.region) {
                    ForEach(group.cams) { cam in
                        Button {
                            activeURL = IdentifiedURL(url: URL(string: cam.url)!)
                        } label: {
                            row(cam)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .searchable(text: $query, prompt: "Search cameras")
        .navigationTitle("Live Cameras")
        .sheet(item: $activeURL) { wrapped in
            SafariView(url: wrapped.url)
                .ignoresSafeArea()
        }
    }

    // MARK: - Row

    private func row(_ c: LiveCamera) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "video.fill")
                .foregroundStyle(.secondary)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(c.name).font(.body).fontWeight(.medium)
                Text(c.provider).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "arrow.up.right.square")
                .foregroundStyle(.tertiary)
        }
        .contentShape(Rectangle())
    }

    // MARK: - Hero (PIERVIZ)

    private func heroCard(_ c: LiveCamera) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                Text("UNDERWATER GROUND TRUTH")
                    .font(.caption).fontWeight(.semibold).tracking(0.8)
            }
            .foregroundStyle(.white.opacity(0.9))

            Text(c.name)
                .font(.title3).fontWeight(.bold)
                .foregroundStyle(.white)
            if let note = c.note {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                Text(c.provider)
                    .font(.caption)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(.white.opacity(0.2), in: Capsule())
                    .foregroundStyle(.white)
                Spacer()
                Image(systemName: "play.circle.fill")
                    .font(.title)
                    .foregroundStyle(.white)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Color.blue, Color.teal, Color.indigo],
                startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

// MARK: - Helpers

private struct IdentifiedURL: Identifiable {
    let url: URL
    var id: URL { url }
}

private struct SafariView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController {
        let cfg = SFSafariViewController.Configuration()
        cfg.entersReaderIfAvailable = false
        let vc = SFSafariViewController(url: url, configuration: cfg)
        vc.dismissButtonStyle = .done
        return vc
    }
    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}

#Preview {
    NavigationStack { CamerasView() }
}
