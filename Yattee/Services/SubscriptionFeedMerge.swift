//
//  SubscriptionFeedMerge.swift
//  Yattee
//
//  Combines refreshed feed results with the feed already on screen, so an
//  automatic refresh never shortens the list the user is scrolling.
//

import Foundation

enum SubscriptionFeedMerge {
    /// Drops repeated videos, keeping the first. Repeated IDs break the
    /// identity lazy stacks use to hold their scroll position.
    static func uniqued(_ videos: [Video]) -> [Video] {
        var seen = Set<VideoID>()
        return videos.filter { seen.insert($0.id).inserted }
    }

    /// Puts a refreshed first page on top of the pages already loaded.
    ///
    /// Without a video in common there may be a gap between the two, so the
    /// first page then replaces everything. Loaded videos newer than the
    /// page's oldest one that it no longer lists are gone from the feed.
    /// The result is no longer than what was loaded, so a feed that is only
    /// ever refreshed automatically does not grow with every new video.
    static func firstPage(_ firstPage: [Video], onto loaded: [Video]) -> [Video] {
        let firstPage = uniqued(firstPage)
        let freshIDs = Set(firstPage.map(\.id))
        guard loaded.contains(where: { freshIDs.contains($0.id) }) else { return firstPage }

        let oldestFresh = firstPage.compactMap(\.publishedAt).min() ?? .distantFuture
        let olderPages = loaded.filter {
            !freshIDs.contains($0.id) && ($0.publishedAt ?? .distantPast) <= oldestFresh
        }
        return Array((firstPage + olderPages).prefix(max(firstPage.count, loaded.count)))
    }

    /// Fills a feed the server has only partly gathered with the videos already
    /// loaded for the subscribed channels, newest first, up to the size of a
    /// complete response.
    static func partial(
        _ partial: [Video],
        filledFrom loaded: [Video],
        subscribedChannelIDs: Set<String>,
        limit: Int
    ) -> [Video] {
        let stillSubscribed = loaded.filter { subscribedChannelIDs.contains($0.author.id) }
        let combined = uniqued(partial + stillSubscribed)
            .sorted { ($0.publishedAt ?? .distantPast) > ($1.publishedAt ?? .distantPast) }
        return Array(combined.prefix(limit))
    }
}
