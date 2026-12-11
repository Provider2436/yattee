//
//  InvidiousProxyURLTests.swift
//  YatteeTests
//
//  Tests that proxied stream URLs work with Invidious Companion.
//

import Foundation
import Testing
@testable import Yattee

@Suite("Invidious Proxy URL")
struct InvidiousProxyURLTests {
    private let instance = Instance(
        type: .invidious,
        url: URL(string: "https://invi.example.com")!,
        proxiesVideos: true
    )

    @Test("The proxied URL goes to the instance and names the original server")
    func addsHost() throws {
        let original = URL(string: "https://rr3---sn-abc.googlevideo.com/videoplayback?expire=1&c=WEB&itag=18")!
        let proxied = InvidiousAPI.proxiedURL(instance: instance, originalURL: original)
        let components = try #require(URLComponents(url: proxied, resolvingAgainstBaseURL: false))

        #expect(components.host == "invi.example.com")
        #expect(components.path == "/videoplayback")
        let items = components.queryItems ?? []
        #expect(items.filter { $0.name == "host" }.map(\.value) == ["rr3---sn-abc.googlevideo.com"])
        #expect(items.contains(URLQueryItem(name: "itag", value: "18")))
        #expect(items.contains(URLQueryItem(name: "c", value: "WEB")))
    }
}
