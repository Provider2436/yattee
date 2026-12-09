//
//  IdleQueueBar.swift
//  Yattee
//
//  Bar shown in place of the mini player while videos are queued but nothing is playing.
//

import SwiftUI

#if os(iOS) || os(macOS)

/// The bar at the bottom of the screen: the mini player while a video is
/// loaded, or the waiting queue when there is only that.
struct PlayerBarView: View {
    @Environment(\.appEnvironment) private var appEnvironment

    /// Whether this is displayed as a tab bottom accessory (affects styling)
    var isTabAccessory: Bool = false

    var body: some View {
        if appEnvironment?.queueManager.hasIdleQueue == true {
            IdleQueueBar(isTabAccessory: isTabAccessory)
        } else {
            MiniPlayerView(isTabAccessory: isTabAccessory)
        }
    }
}

/// Shows the next queued video with buttons to start or clear the queue.
/// Tapping the title opens the queue.
struct IdleQueueBar: View {
    @Environment(\.appEnvironment) private var appEnvironment
    @Environment(\.presentAppSheet) private var presentAppSheet

    var isTabAccessory: Bool = false

    private var queue: [QueuedVideo] { appEnvironment?.playerService.state.queue ?? [] }

    private var title: String {
        guard let video = queue.first?.video else { return "" }
        return appEnvironment?.deArrowBrandingProvider.title(for: video) ?? video.title
    }

    private var subtitle: String {
        let upNext = String(localized: "queue.section.upNext")
        let count = String(localized: "queue.section.count \(queue.count)")
        return "\(upNext) · \(count)"
    }

    var body: some View {
        if isTabAccessory {
            content
                .padding(.leading, 16)
                .padding(.trailing, 8)
                .padding(.vertical, 8)
        } else {
            content
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .frame(maxWidth: 420)
                .glassBackground(.regular, in: .capsule, fallback: .regularMaterial)
                .clipShape(Capsule())
                .shadow(color: .black.opacity(0.25), radius: 8, y: 4)
        }
    }

    private var content: some View {
        HStack(spacing: 8) {
            Button {
                presentAppSheet(.queue(halfHeight: true))
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "list.bullet")
                        .foregroundStyle(.secondary)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(title)
                            .font(.subheadline)
                            .fontWeight(.medium)
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                appEnvironment?.queueManager.playIdleQueue()
            } label: {
                Image(systemName: "play.fill")
                    .font(.title3)
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "video.context.play"))

            Button {
                appEnvironment?.queueManager.clearQueue()
            } label: {
                Image(systemName: "xmark")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "queue.idle.clear", defaultValue: "Clear Queue"))
        }
    }
}

#endif
