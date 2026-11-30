//
//  InputMediaMovieTests.swift
//  VideoWindowsTests
//
//  Created by Claude/Stuart Rankin on 11/30/26.
//

import AVFoundation
import Foundation
import Testing
@testable import VideoWindows

/// Finds this test bundle, which holds the test movie.
private final class TestBundleToken
{
}

/// Playing a movie once or over and over (Input > Repeat Movie).
@MainActor
struct InputMediaMovieTests
{
    /// A one-second test pattern movie.
    let Movie = Bundle(for: TestBundleToken.self).url(forResource: "OneSecondTestMovie", withExtension: "mp4")

    /// The player showing the movie, if one is.
    func Player(_ Media: InputMedia) -> AVPlayer?
    {
        if case .Movie(let Player) = Media.Content
        {
            return Player
        }
        return nil
    }

    @Test func MoviesRepeatUnlessToldOtherwise()
    {
        #expect(InputMedia().RepeatsMovie)
    }

    @Test func AMovieThatDoesNotRepeatPlaysOnceAndStopsOnItsLastFrame() async throws
    {
        let File = try #require(Movie)
        let Media = InputMedia()
        Media.RepeatsMovie = false
        Media.PlayMovie(File)
        try await Task.sleep(for: .seconds(2))
        #expect(Media.MovieFinished)
        let Player = try #require(Player(Media))
        #expect(Player.rate == 0)
        // Still showing the movie, at its end.
        #expect(Player.currentItem != nil)
        #expect(Player.currentTime().seconds > 0.9)
    }

    @Test func ARepeatingMovieStartsAgainAtItsEnd() async throws
    {
        let File = try #require(Movie)
        let Media = InputMedia()
        Media.PlayMovie(File)
        try await Task.sleep(for: .seconds(1.6))
        #expect(!Media.MovieFinished)
        let Player = try #require(Player(Media))
        #expect(Player.rate > 0)
        // Into its second time through.
        #expect(Player.currentTime().seconds < 0.9)
    }

    @Test func TurningRepeatOnAfterTheEndStartsTheMovieAgain() async throws
    {
        let File = try #require(Movie)
        let Media = InputMedia()
        Media.RepeatsMovie = false
        Media.PlayMovie(File)
        Media.MovieEnded()
        #expect(Media.MovieFinished)
        Media.RepeatsMovie = true
        #expect(!Media.MovieFinished)
        #expect(try #require(Player(Media)).rate > 0)
    }

    @Test func StoppingClearsTheFinishedMovie()
    {
        let Media = InputMedia()
        Media.RepeatsMovie = false
        if let Movie
        {
            Media.PlayMovie(Movie)
        }
        Media.MovieEnded()
        Media.Stop()
        #expect(!Media.MovieFinished)
        #expect(Media.Content.Source == nil)
    }
}
