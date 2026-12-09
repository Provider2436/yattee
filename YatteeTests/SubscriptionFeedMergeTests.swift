//
//  SubscriptionFeedMergeTests.swift
//  YatteeTests
//
//  Tests that automatic feed refreshes don't shorten the loaded feed.
//

import Testing
import Foundation
@testable import Yattee

@Suite("Subscription Feed Merge")
@MainActor
struct SubscriptionFeedMergeTests {

    /// A video published `age` hours before a fixed date.
    private func video(_ age: Int, channel: String = "ch1") -> Video {
        Video(
            id: .global("video\(age)"),
            title: "Video \(age)",
            description: nil,
            author: Author(id: channel, name: channel),
            duration: 100,
            publishedAt: Date(timeIntervalSince1970: 1_700_000_000 - Double(age) * 3600),
            publishedText: nil,
            viewCount: nil,
            likeCount: nil,
            thumbnails: [],
            isLive: false,
            isUpcoming: false,
            scheduledStartTime: nil
        )
    }

    private func ids(_ videos: [Video]) -> [String] {
        videos.map(\.id.videoID)
    }

    @Test("Repeated videos are dropped, keeping the first")
    func uniqued() {
        let result = SubscriptionFeedMerge.uniqued([video(1), video(2), video(1)])
        #expect(ids(result) == ["video1", "video2"])
    }

    @Test("A refreshed first page keeps the older pages and the length")
    func firstPageKeepsOlderPages() {
        let loaded = (1...9).map { video($0) }
        let result = SubscriptionFeedMerge.firstPage((0...2).map { video($0) }, onto: loaded)
        #expect(ids(result) == (0...8).map { "video\($0)" })
    }

    @Test("A first page with nothing in common replaces the feed")
    func firstPageReplacesAcrossGap() {
        let result = SubscriptionFeedMerge.firstPage([video(1), video(2)], onto: [video(8), video(9)])
        #expect(ids(result) == ["video1", "video2"])
    }

    @Test("A video removed from the first page does not come back")
    func firstPageDropsRemovedVideo() {
        let loaded = (1...6).map { video($0) }
        let result = SubscriptionFeedMerge.firstPage([video(1), video(3), video(4)], onto: loaded)
        #expect(ids(result) == ["video1", "video3", "video4", "video5", "video6"])
    }

    @Test("A partial server feed is filled from subscribed channels, newest first")
    func partialIsFilled() {
        let loaded = [video(2, channel: "ch2"), video(3), video(4, channel: "gone"), video(5, channel: "ch2")]
        let result = SubscriptionFeedMerge.partial(
            [video(1), video(3)],
            filledFrom: loaded,
            subscribedChannelIDs: ["ch1", "ch2"],
            limit: 3
        )
        #expect(ids(result) == ["video1", "video2", "video3"])
    }
}

@Suite("Idle Queue")
@MainActor
struct IdleQueueTests {
    @Test("Only the subscriptions feed leaves its following videos out of the queue")
    func queuesFollowingVideos() {
        #expect(!QueueSource.subscriptions(continuation: nil).queuesFollowingVideos)
        #expect(QueueSource.playlist(playlistID: "PL1", continuation: nil).queuesFollowingVideos)
        #expect(QueueSource.manual.queuesFollowingVideos)
    }

    @Test("A queue is idle only while the player is empty")
    func idleQueue() {
        let environment = AppEnvironment.preview
        let state = environment.playerService.state
        let video = Video(
            id: .global("queued"),
            title: "Queued",
            description: nil,
            author: Author(id: "ch1", name: "Channel"),
            duration: 100,
            publishedAt: nil,
            publishedText: nil,
            viewCount: nil,
            likeCount: nil,
            thumbnails: [],
            isLive: false,
            isUpcoming: false,
            scheduledStartTime: nil
        )
        let wasEnabled = environment.settingsManager.queueEnabled
        environment.settingsManager.queueEnabled = true
        defer {
            environment.settingsManager.queueEnabled = wasEnabled
            state.setCurrentVideo(nil, stream: nil)
            environment.queueManager.clearQueue()
        }

        #expect(!environment.queueManager.hasIdleQueue)
        environment.queueManager.addToQueue(video)
        #expect(environment.queueManager.hasIdleQueue)
        state.setCurrentVideo(video, stream: nil)
        #expect(!environment.queueManager.hasIdleQueue)
    }
}
