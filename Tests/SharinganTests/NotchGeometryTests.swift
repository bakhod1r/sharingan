import Testing
import Foundation
import CoreGraphics
@testable import SharinganCore

@Suite("Notch geometry")
struct NotchGeometryTests {

    /// 14" MacBook Pro, points.
    static let notched = NotchScreenMetrics(screenWidth: 1512, menuBarHeight: 37,
                                            notchWidth: 200, notchHeight: 37)
    /// External / notchless display: no cutout, and therefore no HUD at all.
    static let plain = NotchScreenMetrics(screenWidth: 1920, menuBarHeight: 24,
                                          notchWidth: 0, notchHeight: 0)
    static let cutout = CGSize(width: 200, height: 37)
    /// The menu-bar row the island's stem passes through — and where its body
    /// starts. On this machine it is exactly the camera housing's height.
    static let menuBar: CGFloat = 37

    @Test("hardware notch is detected from a non-zero cutout")
    func detectsHardwareNotch() {
        #expect(Self.notched.hasHardwareNotch)
        #expect(!Self.plain.hasHardwareNotch)
    }

    /// The motion layer picks the opening spring or the closing one off this
    /// ordering and nothing else, so the order is the contract: every shape is
    /// ranked, and no two share a rank (a tie would make a real morph read as
    /// "neither growing nor shrinking" and take the closing spring by default).
    @Test("the shapes are strictly ordered by how much room they take")
    func growthRankIsAStrictOrder() {
        let ranks = NotchHUDSize.allCases.map(\.growthRank)
        #expect(Set(ranks).count == NotchHUDSize.allCases.count)

        #expect(NotchHUDSize.hidden.growthRank < NotchHUDSize.idle.growthRank)
        #expect(NotchHUDSize.idle.growthRank < NotchHUDSize.live.growthRank)
        #expect(NotchHUDSize.live.growthRank < NotchHUDSize.activity.growthRank)
        #expect(NotchHUDSize.activity.growthRank < NotchHUDSize.expanded.growthRank)

        // The ordering claims to follow island *area*. Check it actually does on
        // real hardware metrics — `.live` is the widest state but a thin strip,
        // and ranking it above `.activity` would be a lie the springs act on.
        let m = Self.notched
        func area(_ s: NotchHUDSize) -> CGFloat {
            let r = NotchGeometry.layout(m, size: s).island
            return r.width * r.height
        }
        let ordered = NotchHUDSize.allCases.sorted { $0.growthRank < $1.growthRank }
        for (a, b) in zip(ordered, ordered.dropFirst()) {
            #expect(area(a) < area(b))
        }
    }

    /// The radius is a pure function of height so that the drawn shape and the
    /// hit-test mask can be cut from the same number. Two properties matter: it
    /// never moves for the short states (`idle` is the bare cutout, `live` the
    /// cutout plus its lip — both keep the hardware's own 14pt corner), and it
    /// is monotone and bounded, so no island can ever ask for a corner rounder
    /// than half of itself.
    @Test("the bottom radius grows with the island's height, and stays bounded")
    func cornerRadiusFollowsHeight() {
        let base = Self.notched.notchHeight + NotchGeometry.liveLipHeight
        let tallest = NotchGeometry.expandedSize(menuBarHeight: Self.menuBar).height

        // Short states: the notch's own corner, exactly.
        #expect(NotchGeometry.cornerRadius(forHeight: base, baseHeight: base,
                                           maxHeight: tallest)
                == NotchGeometry.cornerRadius)
        // Shorter than the baseline (a metric we never produce, but the mask
        // must not be asked for a negative interpolation) clamps to the base.
        #expect(NotchGeometry.cornerRadius(forHeight: base - 10, baseHeight: base,
                                           maxHeight: tallest)
                == NotchGeometry.cornerRadius)
        // The tallest state we draw reaches the top of the ramp.
        #expect(NotchGeometry.cornerRadius(forHeight: tallest, baseHeight: base,
                                           maxHeight: tallest)
                == NotchGeometry.maxCornerRadius)

        // Monotone, and never outside [base, max] however tall the island gets.
        var previous = NotchGeometry.cornerRadius
        for h in stride(from: base, through: base + 600, by: 7) {
            let r = NotchGeometry.cornerRadius(forHeight: h, baseHeight: base,
                                               maxHeight: tallest)
            #expect(r >= previous)
            #expect(r >= NotchGeometry.cornerRadius)
            #expect(r <= NotchGeometry.maxCornerRadius)
            previous = r
        }

        // And the layouts are cut from it: the two short states share the
        // hardware corner, the panel gets the grown one.
        let m = Self.notched
        #expect(NotchGeometry.layout(m, size: .idle).cornerRadius
                == NotchGeometry.cornerRadius)
        #expect(NotchGeometry.layout(m, size: .live).cornerRadius
                == NotchGeometry.cornerRadius)
        #expect(NotchGeometry.layout(m, size: .expanded).cornerRadius
                == NotchGeometry.maxCornerRadius)
        #expect(NotchGeometry.layout(m, size: .activity).cornerRadius
                > NotchGeometry.cornerRadius)
    }

    @Test("the panel is always big enough for the largest state")
    func panelCoversExpanded() {
        let expanded = NotchGeometry.expandedSize(menuBarHeight: Self.menuBar)
        for size in NotchHUDSize.allCases {
            let l = NotchGeometry.layout(Self.notched, size: size)
            #expect(l.panelSize.width >= expanded.width)
            #expect(l.panelSize.height >= expanded.height)
            // and every drawn rect stays inside the panel
            #expect(l.island.maxX <= l.panelSize.width + 0.01)
            #expect(l.island.maxY <= l.panelSize.height + 0.01)
            #expect(l.island.minX >= -0.01)
            #expect(l.island.minY >= -0.01)
        }
    }

    /// The window must not cover menu-bar pixels the island doesn't need: it
    /// sits above the status items and swallows their clicks.
    @Test("the window's width hugs the current state, centered on the cutout")
    func panelWidthHugsTheState() {
        let m = Self.notched
        let union = NotchGeometry.panelSize(m)

        #expect(NotchGeometry.panelWidth(m, size: .idle) == m.notchWidth)
        #expect(NotchGeometry.panelWidth(m, size: .live)
                == m.notchWidth + 2 * NotchGeometry.earWidth)
        #expect(NotchGeometry.panelWidth(m, size: .expanded) == union.width)
        #expect(NotchGeometry.panelWidth(m, size: .hidden) == 0)

        for size in NotchHUDSize.allCases {
            #expect(NotchGeometry.panelWidth(Self.plain, size: size) == 0)
            let w = NotchGeometry.panelWidth(m, size: size)
            let island = NotchGeometry.layout(m, size: size).island
            let minX = (union.width - w) / 2
            #expect(w <= union.width)
            if !island.isEmpty {
                #expect(island.minX >= minX - 0.01)
                #expect(island.maxX <= minX + w + 0.01)
            }
        }
    }

    /// The window's height per state — the click-through fix. The window used
    /// to be the union of every state at all times and relied on hit-testing +
    /// alpha click-through (which the window server caches, stalely) for
    /// everything below the island; now the closed island's window ends at the
    /// island's own bottom edge, so there is nothing over the screen region the
    /// expansion would occupy.
    @Test("the window's height hugs the current state, not the union")
    func panelHeightHugsTheState() {
        let m = Self.notched
        let union = NotchGeometry.panelSize(m)

        // Closed shapes: the menu-bar row and nothing below it. This is the
        // property the whole fix hangs on: while the island is idle or live,
        // the window reaches nowhere near the browser tab strip.
        #expect(NotchGeometry.panelHeight(m, size: .idle) == m.notchHeight)
        #expect(NotchGeometry.panelHeight(m, size: .live)
                == m.notchHeight + NotchGeometry.liveLipHeight)

        // Open shapes: the T-body's bottom.
        #expect(NotchGeometry.panelHeight(m, size: .activity)
                == NotchGeometry.activitySize(menuBarHeight: Self.menuBar).height)
        #expect(NotchGeometry.panelHeight(m, size: .expanded) == union.height)

        // Hidden, and a notchless display: no window at all.
        #expect(NotchGeometry.panelHeight(m, size: .hidden) == 0)
        for size in NotchHUDSize.allCases {
            #expect(NotchGeometry.panelHeight(Self.plain, size: size) == 0)
        }

        // Every state's island fits the window cut for it, and none needs more
        // than the union the canvas reserves.
        for size in NotchHUDSize.allCases {
            let h = NotchGeometry.panelHeight(m, size: size)
            #expect(NotchGeometry.layout(m, size: size).island.maxY <= h + 0.01)
            #expect(h <= union.height + 0.01)
        }
    }

    /// Ticking a task off the *open* island springs the island shorter; the
    /// window must not move under the spring (`NSWindow` clips its content
    /// view). `panelHeight` therefore reads the row cap, exactly as
    /// `panelSize` does: one expanded window height for the whole churn —
    /// and tall enough for the island at every real count.
    @Test("the expanded window height is pinned to the row cap, not the live count")
    func panelHeightStableWhileTheListChurns() {
        let m = Self.notched
        let heights = Set((0...5).map { count in
            NotchGeometry.panelHeight(m, size: .expanded,
                                      config: .default.withTaskCount(count))
        })
        #expect(heights.count == 1)
        #expect(heights.first == NotchGeometry.panelSize(m).height)

        for count in 0...5 {
            let config = NotchContentConfig.default.withTaskCount(count)
            let island = NotchGeometry.layout(m, size: .expanded, config: config).island
            #expect(island.maxY
                    <= NotchGeometry.panelHeight(m, size: .expanded, config: config) + 0.01)
        }
    }

    @Test("the island is centered on the notch and grows downward only")
    func islandCentered() {
        let idle = NotchGeometry.layout(Self.notched, size: .idle)
        let expanded = NotchGeometry.layout(Self.notched, size: .expanded)
        #expect(abs(idle.island.midX - idle.panelSize.width / 2) < 0.01)
        #expect(abs(expanded.island.midX - expanded.panelSize.width / 2) < 0.01)
        // top edge is pinned to the screen top in every state
        #expect(idle.island.minY == 0)
        #expect(expanded.island.minY == 0)
        // expanded is strictly taller and wider
        #expect(expanded.island.height > idle.island.height)
        #expect(expanded.island.width > idle.island.width)
    }

    /// The closed island paints nothing the housing does not hide: on a light
    /// menu bar (light wallpaper) a lip would be a visible black droplet under
    /// the notch, so there is none — the lip belongs to `.live` alone.
    @Test("idle is exactly the hardware cutout — no lip, nothing visible")
    func idleHugsNotch() {
        let idle = NotchGeometry.layout(Self.notched, size: .idle)
        #expect(idle.island.width == Self.notched.notchWidth)
        #expect(idle.island.height == Self.notched.notchHeight)
        #expect(idle.leftEar == nil)
        #expect(idle.rightEar == nil)
    }

    @Test("live grows ears on both sides of the cutout without covering it")
    func liveEarsFlankTheNotch() throws {
        let live = NotchGeometry.layout(Self.notched, size: .live)
        let left = try #require(live.leftEar)
        let right = try #require(live.rightEar)
        let cutoutMinX = live.panelSize.width / 2 - Self.notched.notchWidth / 2
        let cutoutMaxX = live.panelSize.width / 2 + Self.notched.notchWidth / 2
        #expect(left.maxX <= cutoutMinX + 0.01)
        #expect(right.minX >= cutoutMaxX - 0.01)
        #expect(left.width == NotchGeometry.earWidth)
        #expect(right.width == NotchGeometry.earWidth)
        // ears live in the menu bar row
        #expect(left.maxY <= Self.notched.notchHeight + 0.01)
    }

    @Test("the progress track spans the island's bottom edge while live")
    func progressTrackSpansIsland() throws {
        let live = NotchGeometry.layout(Self.notched, size: .live)
        let track = try #require(live.progressTrack)
        #expect(track.width == live.island.width)
        #expect(track.maxY <= live.island.maxY + 0.01)
        #expect(track.height > 0)
        #expect(NotchGeometry.layout(Self.notched, size: .idle).progressTrack == nil)
    }

    /// The synthetic-notch fallback is gone: a display with no hardware cutout
    /// gets no island, no ears, no track and no panel, in *every* state — and
    /// nothing on it is ever hittable, so the menu bar stays entirely the
    /// menu bar's.
    @Test("a notchless screen has no cutout and no HUD in any state")
    func notchlessScreenHasNoHUD() {
        #expect(Self.plain.cutout == nil)
        #expect(NotchGeometry.panelSize(Self.plain) == .zero)

        for size in NotchHUDSize.allCases {
            let l = NotchGeometry.layout(Self.plain, size: size)
            #expect(l.panelSize == .zero)
            #expect(l.island == .zero)
            #expect(l.island.isEmpty)
            #expect(l.leftEar == nil)
            #expect(l.rightEar == nil)
            #expect(l.progressTrack == nil)
        }
    }

    /// The metrics a `NotchHUDModel` carries *before anyone tells it about a
    /// screen* — `NotchScreenMetrics.none`. The default has to be the safe
    /// answer, because the hit-test mask is cut from these numbers: a plausible
    /// 14"-MacBook-Pro fixture as the default would have any path that drew the
    /// island before `refresh()` ran claim a 200×37 cutout that may not exist.
    @Test("the unwritten default metrics claim no notch, and nothing hittable")
    func defaultMetricsAreNoNotch() {
        let m = NotchScreenMetrics.none
        #expect(!m.hasHardwareNotch)
        #expect(m.cutout == nil)
        #expect(NotchGeometry.panelSize(m) == .zero)
        for size in NotchHUDSize.allCases {
            #expect(NotchGeometry.layout(m, size: size).island.isEmpty)
            #expect(!NotchGeometry.hitTest(CGPoint(x: 0, y: 0), metrics: m, size: size))
            #expect(!NotchGeometry.hitTest(CGPoint(x: 100, y: 10), metrics: m, size: size))
        }
    }

    @Test("a notchless screen is never hittable")
    func notchlessScreenIsNeverHittable() {
        let probes = [CGPoint(x: 0, y: 0), CGPoint(x: 960, y: 0),
                      CGPoint(x: 960, y: 12), CGPoint(x: 960, y: 130),
                      CGPoint(x: 170, y: 4)]
        for size in NotchHUDSize.allCases {
            for p in probes {
                #expect(!NotchGeometry.hitTest(p, metrics: Self.plain, size: size))
            }
        }
    }

    @Test("hidden draws nothing")
    func hiddenIsEmpty() {
        let l = NotchGeometry.layout(Self.notched, size: .hidden)
        #expect(l.island.isEmpty)
        #expect(l.leftEar == nil)
        #expect(l.rightEar == nil)
        #expect(l.progressTrack == nil)
    }

    @Test("hit testing is limited to the rendered shape")
    func hitTestMasksToShape() {
        let m = Self.notched
        let idle = NotchGeometry.layout(m, size: .idle)
        let panelWidth = idle.panelSize.width
        let center = CGPoint(x: panelWidth / 2, y: 4)
        let sideMargin = CGPoint(x: 2, y: 4)          // beside the idle island
        let below = CGPoint(x: panelWidth / 2, y: 200) // under the idle island

        // Idle: only the cutout itself is hittable.
        #expect(NotchGeometry.hitTest(center, metrics: m, size: .idle))
        #expect(!NotchGeometry.hitTest(sideMargin, metrics: m, size: .idle))
        #expect(!NotchGeometry.hitTest(below, metrics: m, size: .idle))

        // Live: the ears reach the panel's edges, so the menu-bar row across
        // the island IS hittable — that is the documented cost of the ears.
        // Everything below the island still falls through.
        let earPoint = CGPoint(x: panelWidth / 2 - m.notchWidth / 2 - 10, y: 10)
        #expect(NotchGeometry.hitTest(earPoint, metrics: m, size: .live))
        #expect(!NotchGeometry.hitTest(below, metrics: m, size: .live))

        // Expanded: the panel body is hittable, its side margins are not.
        #expect(NotchGeometry.hitTest(below, metrics: m, size: .expanded))
        #expect(!NotchGeometry.hitTest(CGPoint(x: 2, y: 200), metrics: m, size: .expanded))

        // Hidden is never hittable.
        #expect(!NotchGeometry.hitTest(center, metrics: m, size: .hidden))
    }

    /// The island is drawn with rounded *bottom* corners, so the mask has to be
    /// cut from the same silhouette: a point inside the island's rect but
    /// outside its rounded corner is menu bar, not island, and a click there
    /// belongs to whatever is underneath.
    @Test("the rounded bottom corners are not hittable, in live and expanded alike")
    func roundedCornersFallThrough() {
        let m = Self.notched
        let live = NotchGeometry.layout(m, size: .live).island
        let expanded = NotchGeometry.layout(m, size: .expanded).island

        for island in [live, expanded] {
            let inset: CGFloat = 2
            let corners = [CGPoint(x: island.minX + inset, y: island.maxY - inset),
                           CGPoint(x: island.maxX - inset, y: island.maxY - inset)]
            for c in corners {
                #expect(island.contains(c))                 // inside the bare rect …
                #expect(!NotchGeometry.islandPath(in: island,
                                                  cornerRadius: NotchGeometry.cornerRadius)
                    .contains(c))                           // … outside the drawn shape
            }
        }
        #expect(!NotchGeometry.hitTest(CGPoint(x: live.minX + 2, y: live.maxY - 2),
                                       metrics: m, size: .live))
        #expect(!NotchGeometry.hitTest(CGPoint(x: expanded.maxX - 2, y: expanded.maxY - 2),
                                       metrics: m, size: .expanded))
        // The straight part of the bottom edge, between the corners, still is.
        #expect(NotchGeometry.hitTest(CGPoint(x: live.midX, y: live.maxY - 2),
                                      metrics: m, size: .live))
        #expect(NotchGeometry.hitTest(CGPoint(x: expanded.midX, y: expanded.maxY - 2),
                                      metrics: m, size: .expanded))
    }

    /// The expanded island has to be tall enough for what the panel puts in it —
    /// the timer row, `NotchTaskRows.defaultLimit` task rows, the quick actions
    /// and the status strip — or the `.clipShape` crops the bottom off. A SwiftUI
    /// replica of the panel measures a **288pt body** at five rows, and the body
    /// is everything below the menu bar, so the island is the menu-bar row plus
    /// that. (It was 278 of body under a 37pt cutout — 321 — before the T moved
    /// the content out of the menu-bar row and gave it a 10pt top padding of its
    /// own instead of a 6pt gap under the camera housing.)
    @Test("the expanded island fits the panel's full content")
    func expandedIslandFitsItsContent() {
        let expanded = NotchGeometry.layout(Self.notched, size: .expanded)
        let size = NotchGeometry.expandedSize(menuBarHeight: Self.menuBar)
        #expect(size.height >= Self.menuBar + 256)
        #expect(expanded.island.height == size.height)
        #expect(expanded.panelSize.height >= expanded.island.height)
        // …and every pixel of that content is *below* the menu bar: the body is
        // the whole of it, and it is as tall as the measured stack.
        #expect(expanded.body.minY == Self.menuBar)
        #expect(expanded.body.height >= 256)
    }
}

/// The island is a **T**: a stem the width of the hardware cutout through the
/// menu-bar row, and a body that starts *below* the menu bar. The drawn shape and
/// the hit-test mask are the same path, so these tests pin both at once — and the
/// one they really pin is the mask, because the panel floats above the menu bar
/// and everything the mask claims but the island does not draw is a menu-bar
/// click the user loses.
///
/// The island shipped as a top-anchored rectangle 340pt wide, which is 70pt of
/// black — and of dead hit region — over the menu-bar titles either side of the
/// notch. That is the bug these tests exist to keep fixed.
@Suite("Notch T-shape")
struct NotchTeeTests {
    static let m = NotchScreenMetrics(screenWidth: 1512, menuBarHeight: 37,
                                      notchWidth: 200, notchHeight: 37)
    static let menuBar: CGFloat = 37

    static var panelWidth: CGFloat { NotchGeometry.panelSize(m).width }
    static var cutoutMinX: CGFloat { panelWidth / 2 - m.notchWidth / 2 }
    static var cutoutMaxX: CGFloat { panelWidth / 2 + m.notchWidth / 2 }

    private static func hit(_ p: CGPoint, _ size: NotchHUDSize) -> Bool {
        NotchGeometry.hitTest(p, metrics: m, size: size)
    }

    /// **The bug, pinned.** A point in the menu-bar row, 100pt to the left of the
    /// cutout's edge — where `File`, `Edit`, `View` live — is not the island's,
    /// in either wide state. The same point 100pt to the *right* is the status
    /// items', and is not the island's either.
    @Test("the menu bar either side of the notch is not hittable while the island is wide")
    func menuBarSurvivesTheWideStates() {
        for size in [NotchHUDSize.expanded, .activity] {
            for y in [CGFloat(2), 10, 18, 30, Self.menuBar - 1] {
                #expect(!Self.hit(CGPoint(x: Self.cutoutMinX - 100, y: y), size))
                #expect(!Self.hit(CGPoint(x: Self.cutoutMaxX + 100, y: y), size))
            }
        }
    }

    /// The three regions the T is made of, in `.expanded`: the stem is HUD, the
    /// body is HUD, and the notch-row *gap* between the stem's edge and the body's
    /// edge — the strip the old rectangle swallowed — is not.
    @Test("stem and body are hittable; the notch-row gap between them is not")
    func theTeeIsHittableExactlyWhereItIsDrawn() {
        let l = NotchGeometry.layout(Self.m, size: .expanded)

        // The stem: over the camera housing, in the menu-bar row.
        #expect(Self.hit(CGPoint(x: l.panelSize.width / 2, y: 4), .expanded))
        #expect(Self.hit(CGPoint(x: Self.cutoutMinX + 4, y: Self.menuBar - 2), .expanded))

        // The body: below the menu bar, out to its own edges.
        #expect(Self.hit(CGPoint(x: l.panelSize.width / 2, y: Self.menuBar + 8), .expanded))
        #expect(Self.hit(CGPoint(x: l.island.minX + 4, y: l.island.midY), .expanded))
        #expect(Self.hit(CGPoint(x: l.island.maxX - 4, y: l.island.midY), .expanded))

        // The gap: the menu-bar row, between the stem's edge and the body's. It
        // is inside the island's *bounding box* — and outside its path.
        for x in [Self.cutoutMinX - 20, Self.cutoutMinX - 60,
                  Self.cutoutMaxX + 20, Self.cutoutMaxX + 60] {
            let p = CGPoint(x: x, y: 8)
            #expect(l.island.contains(p))              // inside the bare rect …
            #expect(!Self.hit(p, .expanded))           // … and outside the shape
        }
    }

    /// The body begins exactly at the menu bar's bottom edge, and the stem is
    /// exactly the cutout — no wider, or it is eating menu bar for nothing.
    @Test("the body starts below the menu bar and the stem is the cutout's width")
    func theBodyStartsBelowTheMenuBar() {
        for size in [NotchHUDSize.expanded, .activity] {
            let l = NotchGeometry.layout(Self.m, size: size)
            #expect(l.silhouette.stemWidth == Self.m.notchWidth)
            #expect(l.silhouette.bodyTop == Self.menuBar)
            #expect(l.body.minY == Self.menuBar)
            #expect(l.body.maxY == l.island.maxY)
            #expect(l.body.width == l.island.width)
            #expect(l.body.height > 0)
            // The island's bounding box still hangs from the top of the screen —
            // the stem lives in it — but nothing in the menu-bar row outside the
            // cutout is drawn.
            #expect(l.island.minY == 0)
            #expect(l.island.width > Self.m.notchWidth)
        }
    }

    /// The concave fillet is the join, and it is *black*: it flares out of the
    /// stem into the menu-bar row over the last `filletRadius` points before the
    /// body, so the island reads as the cutout stretching. It is drawn, so it is
    /// hittable — which is the invariant, not an exception to it.
    @Test("the fillet flares the join outward, and is claimed by the mask")
    func theFilletIsPartOfTheShape() {
        let f = NotchGeometry.filletRadius
        // Hard against the stem, one point above the body's top edge: inside the
        // fillet's flare, so black, so hittable.
        #expect(Self.hit(CGPoint(x: Self.cutoutMinX - 1, y: Self.menuBar - 1), .expanded))
        #expect(Self.hit(CGPoint(x: Self.cutoutMaxX + 1, y: Self.menuBar - 1), .expanded))
        // A fillet's width further out, and a fillet's height up, is past the
        // flare: menu bar again.
        #expect(!Self.hit(CGPoint(x: Self.cutoutMinX - f - 2, y: Self.menuBar - f - 2),
                          .expanded))
        // The flare is bounded: it never reaches beyond `filletRadius` of the
        // cutout, so it can only ever cost the menu bar a 10pt square hard
        // against the camera housing.
        for x in stride(from: Self.cutoutMinX - 60, to: Self.cutoutMinX - f - 0.5, by: 3) {
            for y in stride(from: CGFloat(1), to: Self.menuBar, by: 3) {
                #expect(!Self.hit(CGPoint(x: x, y: y), .expanded))
            }
        }
    }

    /// The short states are untouched: `idle` is the bare cutout and `live`
    /// adds the ears and the progress lip, both flat rectangles in the menu-bar row.
    /// The ears are the point of a notch HUD and `notchEars` is what switches
    /// them off — the T is not a second, silent way to do it.
    @Test("the flat states keep their rectangle")
    func theShortStatesAreUnchanged() {
        for size in [NotchHUDSize.idle, .live] {
            let l = NotchGeometry.layout(Self.m, size: size)
            // A stem as wide as the island is no stem at all: the path degenerates
            // to the rounded-bottom rect these states have always drawn.
            #expect(l.silhouette.stemWidth == l.island.width)
            #expect(l.silhouette.filletRadius == 0)
        }
        // Live still swallows the ears' worth of menu bar, exactly as documented.
        #expect(Self.hit(CGPoint(x: Self.cutoutMinX - 10, y: 10), .live))
        #expect(!Self.hit(CGPoint(x: Self.cutoutMinX - 10, y: 10), .idle))
        // …and the whole of the live island's own row is solid: no waist in it.
        for x in stride(from: Self.cutoutMinX - NotchGeometry.earWidth + 2,
                        to: Self.cutoutMaxX + NotchGeometry.earWidth - 2, by: 5) {
            #expect(Self.hit(CGPoint(x: x, y: 8), .live))
        }
    }

    /// The mask is the *path*, and the path is non-convex, so a point can be
    /// inside the island's rect and outside the island. That is the whole
    /// mechanism — and it must not leak: sweep the entire menu-bar row of the
    /// panel while expanded, and the only thing hittable in it is the cutout
    /// (plus the fillet's flare either side).
    @Test("nothing but the cutout is hittable in the menu-bar row, expanded")
    func theMenuBarRowIsTheCutoutAndNothingElse() {
        let f = NotchGeometry.filletRadius
        for x in stride(from: CGFloat(1), to: Self.panelWidth, by: 2) {
            for y in stride(from: CGFloat(1), to: Self.menuBar, by: 3) {
                let inTheStem = x >= Self.cutoutMinX && x <= Self.cutoutMaxX
                let inTheFlare = x > Self.cutoutMinX - f && x < Self.cutoutMaxX + f
                    && y > Self.menuBar - f
                if !inTheStem && !inTheFlare {
                    #expect(!Self.hit(CGPoint(x: x, y: y), .expanded),
                            "menu bar at (\(x), \(y)) was swallowed by the island")
                }
            }
        }
    }

    /// The row count resizes the island; it must not resize the stem, or a user
    /// with three tasks would get a different amount of menu bar back than a user
    /// with five.
    @Test("the T holds for every config the panel can draw")
    func theTeeHoldsForEveryConfig() {
        for rows in 0...5 {
            for tasks in [true, false] {
                var c = NotchContentConfig.default
                c.showTasks = tasks
                c.taskCount = rows
                let l = NotchGeometry.layout(Self.m, size: .expanded, config: c)
                #expect(l.silhouette.stemWidth == Self.m.notchWidth)
                #expect(l.body.minY == Self.menuBar)
                #expect(l.body.height > 0)
                #expect(!NotchGeometry.hitTest(CGPoint(x: Self.cutoutMinX - 100, y: 10),
                                               metrics: Self.m, size: .expanded, config: c))
                #expect(NotchGeometry.hitTest(CGPoint(x: Self.panelWidth / 2,
                                                      y: Self.menuBar + 6),
                                              metrics: Self.m, size: .expanded, config: c))
            }
        }
    }

    /// A menu bar deeper than the camera housing (an external-display metric, or
    /// a future Mac) must push the body down with it, not leave a strip of menu
    /// bar under the island's shoulder.
    @Test("the body follows the menu bar, not the cutout")
    func theBodyFollowsTheMenuBar() {
        for menuBar in [CGFloat(24), 37, 55] {
            var m = Self.m
            m.menuBarHeight = menuBar
            let l = NotchGeometry.layout(m, size: .expanded)
            // Never above the camera housing, whatever the menu bar claims: the
            // body carries the content, and the housing would eat the top of it.
            let expected = max(menuBar, m.notchHeight)
            #expect(l.body.minY == expected)
            // Just above the body's top edge, well clear of the cutout: menu bar.
            #expect(!NotchGeometry.hitTest(CGPoint(x: Self.cutoutMinX - 50, y: expected - 2),
                                           metrics: m, size: .expanded))
            // Just below it, same column: island.
            #expect(NotchGeometry.hitTest(CGPoint(x: Self.cutoutMinX - 50, y: expected + 4),
                                          metrics: m, size: .expanded))
        }
    }
}

/// The expanded island is sized from the config, not from a constant: a panel
/// with sections switched off must not hang the same slab of black over the
/// screen as a full one.
///
/// Every number these tests pin comes from measuring a structural SwiftUI
/// replica of `NotchExpandedPanel` at the island's real 340pt width and reading
/// `fittingSize` — see the notch settings report for the table. They are the
/// contract: too small clips the content at the `.clipShape` (the bug this
/// feature already shipped once), too large paints dead black over the desktop.
@Suite("Notch expanded sizing")
struct NotchExpandedSizingTests {
    static let cutout = CGSize(width: 200, height: 37)
    static let menuBar: CGFloat = 37
    static let metrics = NotchScreenMetrics(screenWidth: 1512, menuBarHeight: 37,
                                            notchWidth: 200, notchHeight: 37)

    /// The measured body heights, from the replica. The body is now the *whole*
    /// of the island below the menu bar and carries its own 10pt top padding —
    /// where it used to be measured with no top padding at all and have the
    /// cutout's height plus a 6pt gap added on top of it by `expandedSize`. Every
    /// number below is therefore the old one plus 10, re-measured rather than
    /// re-derived: the replica prints 170/168/198/228/258/288 for 0…5 rows
    /// against the shipped 160/158/188/218/248/278.
    @Test("the body height matches the measured replica for the shipped config")
    func bodyMatchesMeasurement() {
        // Replica: five rows, every section on → 288pt of body, and an island of
        // the menu-bar row plus that. The geometry adds `bodySlack` on top, and
        // nothing else.
        // Quick actions now ride the timer row's trailing cluster (5702645), so
        // with the timer shown they cost no section: 288 − (24 + 8) = 256.
        let full = NotchContentConfig.default
        #expect(NotchGeometry.expandedBodyHeight(full)
                == 256 + NotchGeometry.bodySlack)
        #expect(NotchGeometry.expandedSize(full, menuBarHeight: Self.menuBar).height
                == Self.menuBar + 256 + NotchGeometry.bodySlack)

        // Replica: three rows, every section on → 228pt of body.
        var three = full
        three.taskRows = 3
        #expect(NotchGeometry.expandedBodyHeight(three) == 196 + NotchGeometry.bodySlack)

        // Replica: tasks only, five rows → 176pt of body.
        let tasksOnly = NotchContentConfig(showTimerControls: false, showTasks: true,
                                           showQuickActions: false,
                                           showStatusStrip: false, taskRows: 5)
        #expect(NotchGeometry.expandedBodyHeight(tasksOnly) == 176 + NotchGeometry.bodySlack)

        // Replica: timer row only → 79pt of body.
        let timerOnly = NotchContentConfig(showTimerControls: true, showTasks: false,
                                           showQuickActions: false, showStatusStrip: false)
        #expect(NotchGeometry.expandedBodyHeight(timerOnly) == 79 + NotchGeometry.bodySlack)

        // Timer + quick actions, no tasks, no strip: the actions share the timer
        // row, so this is the timer-only 79pt body.
        let noTasks = NotchContentConfig(showTimerControls: true, showTasks: false,
                                         showQuickActions: true, showStatusStrip: false)
        #expect(NotchGeometry.expandedBodyHeight(noTasks) == 79 + NotchGeometry.bodySlack)

        // Replica: nothing on at all → 20pt of body (its own two paddings), which
        // is why the island has a floor.
        let bare = NotchContentConfig(showTimerControls: false, showTasks: false,
                                      showQuickActions: false, showStatusStrip: false)
        #expect(NotchGeometry.expandedBodyHeight(bare) == 20 + NotchGeometry.bodySlack)
    }

    @Test("switching a section off makes the island materially shorter")
    func sectionsShrinkTheIsland() {
        let full = NotchContentConfig.default
        let fullH = NotchGeometry.expandedSize(full, menuBarHeight: Self.menuBar).height

        for keyPath: WritableKeyPath<NotchContentConfig, Bool> in [
            \.showTimerControls, \.showTasks, \.showQuickActions, \.showStatusStrip
        ] {
            // Quick actions ride the timer row when it is shown: switching them
            // off there frees no height, by design.
            if keyPath == \.showQuickActions && full.showTimerControls { continue }
            var c = full
            c[keyPath: keyPath] = false
            let h = NotchGeometry.expandedSize(c, menuBarHeight: Self.menuBar).height
            // Every section costs at least its own height plus the stack gap it
            // takes: nothing here is free, so nothing may shrink by nothing.
            #expect(h < fullH)
        }

        var bare = full
        bare.showTimerControls = false
        bare.showTasks = false
        bare.showQuickActions = false
        bare.showStatusStrip = false
        let bareH = NotchGeometry.expandedSize(bare, menuBarHeight: Self.menuBar).height
        // Every section off is not "a bit shorter", it is a different island:
        // less than half the full one, i.e. no 300pt slab over an empty panel.
        #expect(bareH < fullH / 2)
    }

    @Test("more task rows make a taller island, monotonically")
    func rowsGrowTheIsland() {
        var heights: [CGFloat] = []
        for rows in NotchContentConfig.taskRowRange {
            var c = NotchContentConfig.default
            c.taskRows = rows
            heights.append(NotchGeometry.expandedSize(c, menuBarHeight: Self.menuBar).height)
        }
        for (a, b) in zip(heights, heights.dropFirst()) {
            #expect(b > a)
            // One row is the measured 30pt (a 28pt row plus the list's 2pt gap).
            #expect(b - a == NotchGeometry.taskRowHeight + NotchGeometry.taskRowSpacing)
        }
        // Five rows against three: 60pt (218 → 278 of body), measured.
        #expect(heights.last! - heights.first! == 60)
        // …and rows cost nothing at all when the task list is off.
        var off = NotchContentConfig.default
        off.showTasks = false
        var off3 = off
        off3.taskRows = 3
        #expect(NotchGeometry.expandedSize(off, menuBarHeight: Self.menuBar)
                == NotchGeometry.expandedSize(off3, menuBarHeight: Self.menuBar))
    }

    /// The floor is not arbitrary: the motion layer springs a morph on
    /// `growthRank`, which claims `.expanded` is bigger than `.activity`. An
    /// island sized from an all-off config would be 57pt tall and make that a
    /// lie, so the expanded island never goes under the announcement's height.
    @Test("the island never shrinks below the cutout plus a minimum")
    func heightHasAFloor() {
        let bare = NotchContentConfig(showTimerControls: false, showTasks: false,
                                      showQuickActions: false, showStatusStrip: false)
        let h = NotchGeometry.expandedSize(bare, menuBarHeight: Self.menuBar).height
        #expect(h >= NotchGeometry.activitySize(menuBarHeight: Self.menuBar).height)
        #expect(h > Self.cutout.height + NotchGeometry.liveLipHeight)

        // …and it is still an ordered morph for every config: the expanded
        // island outranks every shorter state, whatever the user switched off.
        var m = Self.metrics
        for cfg in [bare, .default] {
            for cutoutHeight in [CGFloat(32), 37, 44] {
                m.notchHeight = cutoutHeight
                let expanded = NotchGeometry.layout(m, size: .expanded, config: cfg).island
                let idle = NotchGeometry.layout(m, size: .idle, config: cfg).island
                let activity = NotchGeometry.layout(m, size: .activity, config: cfg).island
                #expect(expanded.width * expanded.height > activity.width * activity.height)
                #expect(expanded.width * expanded.height > idle.width * idle.height)
            }
        }
    }

    /// The panel is the union of every state, so it has to grow with whatever
    /// the config made the expanded island — and the island has to stay inside
    /// it, or the `.clipShape` crops the panel's own content.
    @Test("the panel still covers the island for every config")
    func panelCoversEveryConfig() {
        for ears in NotchEarsMode.allCases {
            for rows in NotchContentConfig.taskRowRange {
                for tasks in [true, false] {
                    let c = NotchContentConfig(ears: ears, showTimerControls: true,
                                               showTasks: tasks, showQuickActions: true,
                                               showStatusStrip: true, taskRows: rows)
                    for size in NotchHUDSize.allCases {
                        let l = NotchGeometry.layout(Self.metrics, size: size, config: c)
                        #expect(l.island.maxX <= l.panelSize.width + 0.01)
                        #expect(l.island.maxY <= l.panelSize.height + 0.01)
                        #expect(l.island.minX >= -0.01)
                    }
                }
            }
        }
    }

    /// The island is the panel's frame, and the panel's content is laid out to
    /// it — so if `.expanded` is drawn at a height the settings did not ask for,
    /// the content is either clipped or floating in black. It must be exactly
    /// the configured size.
    @Test("the expanded layout is cut from the configured size")
    func layoutUsesTheConfiguredSize() {
        var c = NotchContentConfig.default
        c.showTasks = false
        c.showStatusStrip = false
        let expected = NotchGeometry.expandedSize(c, menuBarHeight: Self.menuBar)
        let l = NotchGeometry.layout(Self.metrics, size: .expanded, config: c)
        #expect(l.island.size == expected)
        // …and the mask follows it: a point just under the shortened island is
        // menu bar / desktop again, not HUD.
        let below = CGPoint(x: l.panelSize.width / 2, y: expected.height + 6)
        #expect(!NotchGeometry.hitTest(below, metrics: Self.metrics, size: .expanded, config: c))
        // With everything on, the same point is inside the taller island.
        #expect(NotchGeometry.hitTest(below, metrics: Self.metrics, size: .expanded,
                                      config: .default))
    }
}

/// The ears mode is not a label switch: it changes the island's silhouette, and
/// therefore how much of the menu bar the HUD can swallow. The drawn shape and
/// the hit-test mask are cut from one layout, so these tests pin both at once.
@Suite("Notch ears")
struct NotchEarsGeometryTests {
    static let m = NotchScreenMetrics(screenWidth: 1512, menuBarHeight: 37,
                                      notchWidth: 200, notchHeight: 37)

    private static func config(_ ears: NotchEarsMode) -> NotchContentConfig {
        var c = NotchContentConfig.default
        c.ears = ears
        return c
    }

    @Test("the live island is exactly as wide as the ears it grows")
    func islandWidthFollowsEars() throws {
        let ear = NotchGeometry.earWidth
        let cutoutW = Self.m.notchWidth

        let both = NotchGeometry.layout(Self.m, size: .live, config: Self.config(.both))
        #expect(both.island.width == cutoutW + 2 * ear)
        #expect(both.leftEar != nil)
        #expect(both.rightEar != nil)

        let right = NotchGeometry.layout(Self.m, size: .live, config: Self.config(.trailingOnly))
        #expect(right.island.width == cutoutW + ear)
        #expect(right.leftEar == nil)
        #expect(right.rightEar != nil)

        let none = NotchGeometry.layout(Self.m, size: .live, config: Self.config(.none))
        #expect(none.island.width == cutoutW)
        #expect(none.leftEar == nil)
        #expect(none.rightEar == nil)
        // The progress line survives every mode — it is the one thing "Progress
        // bar only" still shows.
        for mode in NotchEarsMode.allCases {
            let l = NotchGeometry.layout(Self.m, size: .live, config: Self.config(mode))
            let track = try #require(l.progressTrack)
            #expect(track.width == l.island.width)
            #expect(track.maxY <= l.island.maxY + 0.01)
        }
    }

    /// Whatever the mode, the black has to stay glued to the hardware cutout —
    /// a one-eared island *centered* on the panel would slide the cutout off
    /// centre and paint the island half a notch away from the camera housing.
    @Test("the island always covers the cutout, whichever ears are dropped")
    func islandStaysOnTheCutout() {
        for mode in NotchEarsMode.allCases {
            let l = NotchGeometry.layout(Self.m, size: .live, config: Self.config(mode))
            let cutoutMinX = l.panelSize.width / 2 - Self.m.notchWidth / 2
            let cutoutMaxX = l.panelSize.width / 2 + Self.m.notchWidth / 2
            #expect(l.island.minX <= cutoutMinX + 0.01)
            #expect(l.island.maxX >= cutoutMaxX - 0.01)
            #expect(l.island.minY == 0)
        }
    }

    /// The whole point of the setting: dropping an ear must stop the HUD
    /// covering that menu-bar real estate, not merely hide the label on top of
    /// it. The mask is cut from the same layout the shape is drawn from, so a
    /// point in the suppressed ear falls through to the menu bar.
    @Test("a suppressed ear is no longer hittable")
    func suppressedEarsFallThrough() {
        let panelW = NotchGeometry.panelSize(Self.m, config: Self.config(.both)).width
        let cutoutMinX = panelW / 2 - Self.m.notchWidth / 2
        let cutoutMaxX = panelW / 2 + Self.m.notchWidth / 2
        // Dead centre of each ear, in the menu bar row.
        let leftEar = CGPoint(x: cutoutMinX - NotchGeometry.earWidth / 2, y: 10)
        let rightEar = CGPoint(x: cutoutMaxX + NotchGeometry.earWidth / 2, y: 10)
        let overCutout = CGPoint(x: panelW / 2, y: 10)

        func hit(_ p: CGPoint, _ mode: NotchEarsMode) -> Bool {
            NotchGeometry.hitTest(p, metrics: Self.m, size: .live, config: Self.config(mode))
        }

        // Both: the documented cost — both ears are live HUD.
        #expect(hit(leftEar, .both))
        #expect(hit(rightEar, .both))

        // Right only: the left ear's pixels are the menu bar's again.
        #expect(!hit(leftEar, .trailingOnly))
        #expect(hit(rightEar, .trailingOnly))

        // Progress bar only: both ears fall through; only the cutout is HUD,
        // and the cutout is not menu-bar real estate anyone can click anyway.
        #expect(!hit(leftEar, .none))
        #expect(!hit(rightEar, .none))
        #expect(hit(overCutout, .none))
    }

    /// The ears mode narrows the mask; it must narrow the *panel* no further
    /// than the island, and the expanded state must not be affected by it at all
    /// (the panel body has no ears).
    @Test("the ears do not resize the expanded panel")
    func earsDoNotTouchTheExpandedPanel() {
        let sizes = NotchEarsMode.allCases.map {
            NotchGeometry.layout(Self.m, size: .expanded, config: Self.config($0)).island.size
        }
        #expect(Set(sizes.map(\.width)).count == 1)
        #expect(Set(sizes.map(\.height)).count == 1)
    }
}

/// The island is sized from the rows the panel **actually draws** — today's open
/// tasks, bounded by the user's cap — and not from the cap alone. Sizing from the
/// cap is what left a strip of dead black over the screen for rows that did not
/// exist (four tasks in an island built for five), and a full five rows' worth of
/// nothing on a day with no tasks at all.
///
/// Every number here comes from the same structural SwiftUI replica of
/// `NotchExpandedPanel` the rest of the table came from, hosted at the island's
/// real 340pt width and asked for its `fittingSize`. The 0…5 sweep, all sections
/// on (body height, cutout gap excluded):
///
///     rows | task section | body  | island over a 37pt cutout
///        0 |        30    | 160   | 203      ← the empty-state caption
///        1 |        28    | 158   | 201
///        2 |        58    | 188   | 231
///        3 |        88    | 218   | 261
///        4 |       118    | 248   | 291
///        5 |       148    | 278   | 321
///
/// The rows carry the subtask badge and the pomodoro ring the main window's rows
/// carry, which is what took a row from 21pt to 28: the ring is 22pt, inside 3pt
/// of padding either side. The panel *pins* the row to that, so a task with no
/// badges is not a shorter row (it would measure 21) and the island fits the list
/// whatever today's tasks happen to carry.
@Suite("Notch task-row sizing")
struct NotchTaskRowSizingTests {
    static let cutout = CGSize(width: 200, height: 37)
    static let menuBar: CGFloat = 37
    static let metrics = NotchScreenMetrics(screenWidth: 1512, menuBarHeight: 37,
                                            notchWidth: 200, notchHeight: 37)

    /// Cap 5 (the default), told there are `count` tasks today.
    private static func config(count: Int?, cap: Int = 5) -> NotchContentConfig {
        NotchContentConfig(taskRows: cap, taskCount: count)
    }

    private static func height(count: Int?, cap: Int = 5) -> CGFloat {
        NotchGeometry.expandedSize(config(count: count, cap: cap), menuBarHeight: menuBar).height
    }

    /// The row carries what the main window's row carries — subtask badge,
    /// pomodoro ring, play/pause — and the ring is the tallest thing in it. The
    /// panel *pins* the row to `taskRowContentHeight` and hands that same number
    /// to the ring as its diameter, so the drawn row and the reserved row are one
    /// number, whatever the task happens to carry: a task with no subtasks and no
    /// estimate measures 21pt on its own (measured), and is held to 28 here.
    @Test("one task row is the measured 28pt, and its parts add up to it")
    func theRowIsTheConstant() {
        #expect(NotchGeometry.taskRowContentHeight == 22)   // the ring's diameter
        #expect(NotchGeometry.taskRowPadding == 3)
        #expect(NotchGeometry.taskRowHeight == 28)
        #expect(NotchGeometry.taskRowHeight
                == NotchGeometry.taskRowContentHeight + 2 * NotchGeometry.taskRowPadding)
        // One row's section is one row — no spacing to add on its own.
        #expect(NotchGeometry.taskSectionHeight(rows: 1) == NotchGeometry.taskRowHeight)
        // The empty-state caption is still not a row, and still the one place the
        // island is taller with *fewer* tasks (30 against 28).
        #expect(NotchGeometry.emptyTaskListHeight > NotchGeometry.taskRowHeight)
        #expect(NotchGeometry.emptyTaskListHeight < NotchGeometry.taskSectionHeight(rows: 2))
    }

    @Test("the task section matches the measured replica for 0…5 rows")
    func taskSectionMatchesTheReplica() {
        let measured: [Int: CGFloat] = [0: 30, 1: 28, 2: 58, 3: 88, 4: 118, 5: 148]
        for (rows, h) in measured {
            #expect(NotchGeometry.taskSectionHeight(rows: rows) == h)
        }
        // …and the body it lands in, likewise (10 top + 10 bottom + Σ + 8 × n).
        // Quick actions share the timer row, so 32pt (24 + 8) under the replica.
        let body: [Int: CGFloat] = [0: 138, 1: 136, 2: 166, 3: 196, 4: 226, 5: 256]
        for (rows, h) in body {
            #expect(NotchGeometry.expandedBodyHeight(Self.config(count: rows))
                    == h + NotchGeometry.bodySlack)
        }
    }

    /// The defect: the height followed the cap. Four tasks in an island built for
    /// five left a row's worth (30pt) of black above the quick-actions row.
    @Test("the height follows the real row count, not the cap")
    func heightFollowsTheCountNotTheCap() {
        // Four tasks, cap five: an island for four, not for five — the menu-bar
        // row the stem passes through, plus a 258pt body (measured).
        #expect(Self.height(count: 4) == Self.menuBar + 226 + NotchGeometry.bodySlack)
        #expect(Self.height(count: 4) < Self.height(count: 5))
        #expect(Self.height(count: 5) - Self.height(count: 4)
                == NotchGeometry.taskRowHeight + NotchGeometry.taskRowSpacing)

        // Two tasks under a cap of five is the same island as two under a cap of
        // three: what is drawn decides the height, and only what is drawn.
        #expect(Self.height(count: 2, cap: 5) == Self.height(count: 2, cap: 3))

        // Rows 1…5 are monotone, and a row costs the measured 30pt throughout.
        for n in 1..<5 {
            #expect(Self.height(count: n + 1) - Self.height(count: n)
                    == NotchGeometry.taskRowHeight + NotchGeometry.taskRowSpacing)
        }
    }

    /// …and it is still the user's cap that bounds it. Twenty tasks today does
    /// not mean a twenty-row island: the panel draws `cap` of them.
    @Test("the cap still bounds the island")
    func theCapStillBounds() {
        #expect(Self.height(count: 20, cap: 3) == Self.height(count: 3, cap: 3))
        #expect(Self.height(count: 9, cap: 5) == Self.height(count: 5, cap: 5))
        // A cap outside the measured 3…5 range is clamped before it is used, as
        // before — a decoded 40 cannot size the island off the screen.
        #expect(Self.height(count: 40, cap: 40) == Self.height(count: 5, cap: 5))
    }

    /// Nothing planned today used to reserve five rows of black. It now reserves
    /// the caption's height — which is a *real* height, not zero and not a row:
    /// 30pt measured, taller than one row (28) and shorter than two (58). The
    /// island is therefore 2pt taller at zero tasks than at one, the single place
    /// the height is not monotone in the count.
    @Test("the empty state is materially shorter than a full list, and is not one row")
    func emptyStateIsShortButNotARow() {
        let empty = Self.height(count: 0)
        let full = Self.height(count: 5)

        // 211 vs 329: 118pt of dead black gone.
        #expect(empty == Self.menuBar + 138 + NotchGeometry.bodySlack)
        #expect(full - empty == 118)
        // "Materially" shorter — not a rounding: more than a quarter of the tall
        // island, and shorter than every list that has anything in it but one.
        #expect(empty < full * 0.75)
        #expect(empty < Self.height(count: 2))

        // The caption is not a task row, and is not free either.
        #expect(NotchGeometry.emptyTaskListHeight > NotchGeometry.taskRowHeight)
        #expect(Self.height(count: 0) - Self.height(count: 1)
                == NotchGeometry.emptyTaskListHeight - NotchGeometry.taskRowHeight)

        // With the task list switched off entirely there is no caption to make
        // room for, so *that* island is shorter still.
        var off = Self.config(count: 0)
        off.showTasks = false
        #expect(NotchGeometry.expandedSize(off, menuBarHeight: Self.menuBar).height < empty)
    }

    /// An island that was never told the count sizes for the cap — exactly what
    /// the HUD did before. It is the only safe direction to be wrong in: the
    /// island clips its content to its own silhouette, so over-reserving leaves
    /// black, while under-reserving would crop a row the panel drew.
    @Test("an unknown count reserves the cap")
    func unknownCountReservesTheCap() {
        #expect(Self.height(count: nil) == Self.height(count: 5))
        #expect(Self.height(count: nil, cap: 3) == Self.height(count: 3, cap: 3))
        #expect(NotchContentConfig.default.renderedTaskRows
                == NotchContentConfig.default.clampedTaskRows)
        // And the count is not a setting: dropping it gets the cap-sized config
        // back, whatever was stamped on.
        #expect(Self.config(count: 1).sizedForRowCap == NotchContentConfig.default)
        #expect(NotchContentConfig.default.withTaskCount(2).renderedTaskRows == 2)
    }

    /// The load-bearing invariant. Whatever the count does to the island, the
    /// hit-test mask is cut from that same island — anything the mask claims but
    /// the panel does not draw is a click at the top of the screen the user
    /// loses, and anything drawn outside it is black that cannot be clicked.
    @Test("the mask follows the shortened island, and the panel still covers it")
    func maskAndPanelFollowTheCount() {
        for count in [0, 1, 2, 3, 4, 5] {
            let c = Self.config(count: count)
            let l = NotchGeometry.layout(Self.metrics, size: .expanded, config: c)
            let expected = NotchGeometry.expandedSize(c, menuBarHeight: Self.menuBar)

            // Drawn == masked == computed.
            #expect(l.island.size == expected)
            #expect(NotchGeometry.hitTest(CGPoint(x: l.panelSize.width / 2,
                                                  y: expected.height - 4),
                                          metrics: Self.metrics, size: .expanded, config: c))
            // A point just below is the desktop again, not HUD.
            #expect(!NotchGeometry.hitTest(CGPoint(x: l.panelSize.width / 2,
                                                   y: expected.height + 6),
                                           metrics: Self.metrics, size: .expanded, config: c))
            // And the island never leaves the panel, in any state.
            for size in NotchHUDSize.allCases {
                let l = NotchGeometry.layout(Self.metrics, size: size, config: c)
                #expect(l.island.maxY <= l.panelSize.height + 0.01)
                #expect(l.island.maxX <= l.panelSize.width + 0.01)
                #expect(l.island.minX >= -0.01)
            }
        }

        // The *window*, though, is deliberately pinned to the cap: it must not
        // resize under an island that is still springing to its new height, and
        // it costs nothing to leave at the maximum (the mask, not the window, is
        // what gives the menu bar back).
        let atCap = NotchGeometry.panelSize(Self.metrics, config: Self.config(count: nil))
        for count in [0, 1, 2, 3, 4, 5] {
            #expect(NotchGeometry.panelSize(Self.metrics,
                                            config: Self.config(count: count)) == atCap)
        }
    }

    /// The floor that keeps `growthRank` honest survives the smallest island the
    /// count can produce: `.expanded` is still the biggest shape, or the motion
    /// layer springs it *shut* as it opens.
    @Test("an empty list still outranks every shorter state")
    func emptyListStillOutranksTheOtherStates() {
        var bare = Self.config(count: 0)
        bare.showTimerControls = false
        bare.showQuickActions = false
        bare.showStatusStrip = false

        var m = Self.metrics
        for cfg in [Self.config(count: 0), Self.config(count: 1), bare] {
            for cutoutHeight in [CGFloat(32), 37, 44] {
                m.notchHeight = cutoutHeight
                func area(_ s: NotchHUDSize) -> CGFloat {
                    let r = NotchGeometry.layout(m, size: s, config: cfg).island
                    return r.width * r.height
                }
                #expect(area(.expanded) > area(.activity))
                #expect(area(.expanded) > area(.live))
                #expect(area(.expanded) > area(.idle))
            }
        }
    }
}

/// The animating-silhouette morph's safety contract, in the row where it is
/// safety: within the **menu-bar row**, every intermediate shape (frame and
/// silhouette lerped together, as the critically damped springs do) is
/// contained in the union of the two endpoint paths — which the union-mask
/// hold (`hitTest(_:metrics:size:holdSize:config:)`) claims for the morph's
/// duration, so no frame of the morph paints black over a menu-bar pixel the
/// mask calls click-through. Below the menu bar the intermediate body can
/// transiently poke outside the union (wide-and-short morphing to
/// narrow-and-tall); those pixels sit over the desktop, are click-through,
/// and are the same cosmetic overhang the pre-morph design already accepted.
@Suite("Notch morph mask safety")
struct NotchMorphMaskTests {
    static let m = NotchScreenMetrics(screenWidth: 1512, menuBarHeight: 37,
                                      notchWidth: 200, notchHeight: 37)

    private func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat {
        a + (b - a) * t
    }

    private func lerp(_ a: CGRect, _ b: CGRect, _ t: CGFloat) -> CGRect {
        CGRect(x: lerp(a.minX, b.minX, t), y: lerp(a.minY, b.minY, t),
               width: lerp(a.width, b.width, t), height: lerp(a.height, b.height, t))
    }

    private func lerp(_ a: NotchSilhouette, _ b: NotchSilhouette,
                      _ t: CGFloat) -> NotchSilhouette {
        NotchSilhouette(stemWidth: lerp(a.stemWidth, b.stemWidth, t),
                        bodyTop: lerp(a.bodyTop, b.bodyTop, t),
                        cornerRadius: lerp(a.cornerRadius, b.cornerRadius, t),
                        bodyTopRadius: a.bodyTopRadius,
                        filletRadius: lerp(a.filletRadius, b.filletRadius, t))
    }

    private func assertMorphContained(from: NotchHUDSize, to: NotchHUDSize) {
        let a = NotchGeometry.layout(Self.m, size: from)
        let b = NotchGeometry.layout(Self.m, size: to)
        let pathA = NotchGeometry.islandPath(in: a.island, silhouette: a.silhouette)
        let pathB = NotchGeometry.islandPath(in: b.island, silhouette: b.silhouette)

        for t in [CGFloat(0.25), 0.5, 0.75] {
            let rect = lerp(a.island, b.island, t)
            let mid = NotchGeometry.islandPath(
                in: rect, silhouette: lerp(a.silhouette, b.silhouette, t))
            // A grid over the intermediate rect's menu-bar row: every point the
            // intermediate shape paints there must be inside one of the
            // endpoint masks — that row is live menu-bar real estate.
            let menuBar: CGFloat = 37
            for xi in 0...80 {
                for yi in 0...20 {
                    let p = CGPoint(x: rect.minX + rect.width * CGFloat(xi) / 80,
                                    y: rect.minY + menuBar * CGFloat(yi) / 20)
                    if mid.contains(p) {
                        #expect(pathA.contains(p) || pathB.contains(p),
                                "escaped union at t=\(t), point \(p), \(from)→\(to)")
                    }
                }
            }
        }
    }

    @Test("intermediate morph shapes stay inside the union of the endpoints")
    func morphIsContainedInUnion() {
        assertMorphContained(from: .live, to: .expanded)
        assertMorphContained(from: .idle, to: .expanded)
        assertMorphContained(from: .expanded, to: .live)
        assertMorphContained(from: .live, to: .activity)
    }

    @Test("the union hit test honors the held state's mask, and only then")
    func unionHitTest() {
        let expanded = NotchGeometry.layout(Self.m, size: .expanded)
        // A point in the expanded body, well below the menu bar and off the
        // live island entirely.
        let p = CGPoint(x: expanded.island.midX - 200, y: expanded.island.maxY - 20)

        #expect(NotchGeometry.hitTest(p, metrics: Self.m, size: .expanded))
        #expect(!NotchGeometry.hitTest(p, metrics: Self.m, size: .live))
        #expect(NotchGeometry.hitTest(p, metrics: Self.m, size: .live,
                                      holdSize: .expanded))
        #expect(!NotchGeometry.hitTest(p, metrics: Self.m, size: .live,
                                       holdSize: nil))
        // A held `.hidden` contributes nothing.
        let hiddenHold = NotchGeometry.hitTest(p, metrics: Self.m, size: .live,
                                               holdSize: .hidden)
        #expect(!hiddenHold)
    }
}
