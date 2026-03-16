import SwiftUI

struct DrumAvatarView: View {
    @EnvironmentObject private var model: DrumKitModel
    @Environment(\.openWindow) private var openWindow

    // 0:diamond 1:visualkei 2:stand 3:punk 4:kuma 5:porcelain 6:polkadot
    private let avatarNames = [
        "diamond", "visualkei", "stand", "punk", "kuma", "porcelain", "polkadot"
    ]

    // ── Base animation ────────────────────────────────────────────────────
    @State private var beatScale:    CGFloat = 1.0
    @State private var popScale:     CGFloat = 1.0
    @State private var flashOpacity: CGFloat = 0.0
    @State private var ringScale:    CGFloat = 0.8
    @State private var ringOpacity:  CGFloat = 0.0

    // ── 3D orientation ────────────────────────────────────────────────────
    @State private var yTilt:    Double  = 5.0   // base tilt; kick → 15°→5°
    @State private var xTilt:    Double  = 0.0   // hihat pitch
    @State private var spinAngle: Double = 0.0   // avatar switch Y-spin

    // ── diamond: 20 cyan/blue shards ──────────────────────────────────────
    @State private var fragProgress: CGFloat = 0
    @State private var fragOpacity:  CGFloat = 0

    // ── visualkei: 3-ring mandala ─────────────────────────────────────────
    @State private var mandalaRot:     Double  = 0
    @State private var mandalaScale2:  CGFloat = 1.0
    @State private var mandalaScale3:  CGFloat = 1.0
    @State private var mandalaOpacity: CGFloat = 0

    // ── stand: 12 white threads ───────────────────────────────────────────
    @State private var threadProgress: CGFloat = 0
    @State private var threadOpacity:  CGFloat = 0

    // ── punk: red flash + lightning + big shake ───────────────────────────
    @State private var redOpacity:       CGFloat = 0
    @State private var punkShake:        CGFloat = 0
    @State private var lightningOpacity: CGFloat = 0

    // ── kuma: 15 pink stars ───────────────────────────────────────────────
    @State private var starProgress: CGFloat = 0
    @State private var starOpacity:  CGFloat = 0

    // ── porcelain: 8 crack lines ──────────────────────────────────────────
    @State private var crackProgress: CGFloat = 0
    @State private var crackOpacity:  CGFloat = 0

    // ── polkadot: 3 staggered dot-rings ──────────────────────────────────
    @State private var ripple1Scale:   CGFloat = 0.3
    @State private var ripple1Opacity: CGFloat = 0
    @State private var ripple2Scale:   CGFloat = 0.3
    @State private var ripple2Opacity: CGFloat = 0
    @State private var ripple3Scale:   CGFloat = 0.3
    @State private var ripple3Opacity: CGFloat = 0

    // ── Pre-computed particle layouts (deterministic pseudo-random) ────────
    private static let diamondParticles: [(a: Double, dist: CGFloat, size: CGFloat)] =
        (0..<20).map { i in
            let a    = (Double(i) * 18.0 + Double(i * 137 % 17) - 8.0) * .pi / 180.0
            let dist = CGFloat(140 + i * 23 % 80)
            let size = CGFloat(5  + i * 17 % 11)
            return (a, dist, size)
        }

    private static let standParticles: [(a: Double, len: CGFloat)] =
        (0..<12).map { i in
            let a   = Double(i) * 30.0 + Double(i * 73 % 25) - 12.0
            let len = CGFloat(100 + i * 31 % 100)
            return (a, len)
        }

    private static let kumaParticles: [(a: Double, dist: CGFloat, size: CGFloat)] =
        (0..<15).map { i in
            let a    = (Double(i) * 24.0 + Double(i * 47 % 17) - 8.0) * .pi / 180.0
            let dist = CGFloat(100 + i * 29 % 100)
            let size = CGFloat(12  + i * 19 % 17)
            return (a, dist, size)
        }

    private static let porcelainParticles: [(a: Double, len: CGFloat)] =
        (0..<8).map { i in
            let a   = Double(i) * 45.0 + Double(i * 53 % 31) - 15.0
            let len = CGFloat(80 + i * 37 % 80)
            return (a, len)
        }

    private static let dotColors: [Color] = [
        .purple, .pink, .cyan, .yellow, .red, .green, .orange, .blue,
        .mint, .indigo, .teal, .brown, .purple, .pink, .cyan
    ]

    // ── Body ──────────────────────────────────────────────────────────────
    var body: some View {
        ZStack {
            // ① Transparent background (passthrough)
            Color.clear.ignoresSafeArea()

            // ② Polkadot dot-rings (behind image)
            polkadotRipples

            // ③ Ride ring
            Circle()
                .stroke(Color.white, lineWidth: 3)
                .frame(width: 380, height: 380)
                .scaleEffect(ringScale)
                .opacity(ringOpacity)

            // ④ KAGI avatar – 3D tilt + shadow
            Image(avatarNames[model.avatarIndex])
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(maxWidth: 500, maxHeight: 500)
                .rotation3DEffect(.degrees(xTilt),         axis: (x: 1, y: 0, z: 0))
                .rotation3DEffect(.degrees(yTilt + spinAngle), axis: (x: 0, y: 1, z: 0))
                .scaleEffect(beatScale * popScale)
                .shadow(color: .white.opacity(0.3), radius: 20, x: 0, y: 10)
                .offset(x: punkShake)

            // ⑤ Character-specific effects (in front of image)
            characterEffects

            // ⑥ Snare white flash
            Color.white
                .ignoresSafeArea()
                .opacity(flashOpacity)
                .allowsHitTesting(false)

            // ⑦ Punk red flash
            Color.red
                .ignoresSafeArea()
                .opacity(redOpacity)
                .allowsHitTesting(false)

            // ⑧ UI overlay
            VStack {
                HStack {
                    Spacer()
                    Button { openWindow(id: "settings") } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.title2)
                            .foregroundStyle(.white.opacity(0.45))
                            .padding(16)
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                Text("♦ \(model.hitCount) hits  [\(model.avatarIndex + 1)/\(avatarNames.count)]")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.3))
                    .padding(.bottom, 10)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.clear)
        .preferredColorScheme(.dark)
        .onAppear { openWindow(id: "settings") }
        .onChange(of: model.kickTrigger)  { _, _ in animateKick() }
        .onChange(of: model.snareTrigger) { _, _ in animateSnare() }
        .onChange(of: model.hihatTrigger) { _, _ in animateHihat() }
        .onChange(of: model.rideTrigger)  { _, _ in animateRide() }
        .onChange(of: model.avatarIndex)  { _, _ in animateAvatarSwitch() }
    }

    // MARK: - Character effect switcher

    @ViewBuilder
    private var characterEffects: some View {
        switch model.avatarIndex {
        case 0: diamondFragments
        case 1: visualkeiMandala
        case 2: standThreads
        case 3: punkLightning
        case 4: kumaStars
        case 5: porcelainCracks
        default: EmptyView()   // 6:polkadot → uses polkadotRipples layer
        }
    }

    // MARK: - diamond: 20 cyan/blue shards scatter

    private var diamondFragments: some View {
        ZStack {
            ForEach(0..<20, id: \.self) { i in
                let p = Self.diamondParticles[i]
                Circle()
                    .fill(i % 2 == 0 ? Color.cyan.opacity(fragOpacity)
                                     : Color.blue.opacity(fragOpacity * 0.75))
                    .frame(width: p.size, height: p.size)
                    .offset(x: CGFloat(cos(p.a)) * p.dist * fragProgress,
                            y: CGFloat(sin(p.a)) * p.dist * fragProgress)
            }
        }
    }

    // MARK: - visualkei: 3-ring mandala – each ring rotates & expands at diff speed

    private var visualkeiMandala: some View {
        ZStack {
            // Ring 1: 12 gold rods at r=80, 1× rotation speed
            ForEach(0..<12, id: \.self) { i in
                RoundedRectangle(cornerRadius: 1)
                    .fill(Color.yellow.opacity(mandalaOpacity))
                    .frame(width: 4, height: 26)
                    .offset(y: -80)
                    .rotationEffect(.degrees(Double(i) * 30.0 + mandalaRot))
            }
            // Ring 2: 8 orange rods, 1.5× speed, expands outward
            ForEach(0..<8, id: \.self) { i in
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.orange.opacity(mandalaOpacity * 0.85))
                    .frame(width: 5, height: 18)
                    .offset(y: -80 * mandalaScale2)
                    .rotationEffect(.degrees(Double(i) * 45.0 + mandalaRot * 1.5))
            }
            // Ring 3: 6 diamond symbols, counter-rotate -0.8×, expands fastest
            ForEach(0..<6, id: \.self) { i in
                Image(systemName: "diamond.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.yellow.opacity(mandalaOpacity * 0.70))
                    .offset(y: -80 * mandalaScale3)
                    .rotationEffect(.degrees(Double(i) * 60.0 - mandalaRot * 0.8))
            }
            // Glow rings
            Circle()
                .stroke(Color.yellow.opacity(mandalaOpacity * 0.35), lineWidth: 1.5)
                .frame(width: 130, height: 130)
            Circle()
                .stroke(Color.orange.opacity(mandalaOpacity * 0.25), lineWidth: 1)
                .frame(width: 220, height: 220)
                .scaleEffect(mandalaScale2)
        }
    }

    // MARK: - stand: 12 white threads radiate outward

    private var standThreads: some View {
        ZStack {
            ForEach(0..<12, id: \.self) { i in
                let p   = Self.standParticles[i]
                let rad = p.a * .pi / 180.0
                Capsule()
                    .fill(Color.white.opacity(threadOpacity))
                    .frame(width: 2, height: p.len * threadProgress)
                    .rotationEffect(.degrees(90.0 - p.a))
                    .offset(x: CGFloat(cos(rad)) * p.len * threadProgress / 2,
                            y: CGFloat(sin(rad)) * p.len * threadProgress / 2)
            }
        }
    }

    // MARK: - punk: yellow lightning bolts from edges

    private var punkLightning: some View {
        ZStack {
            ForEach(0..<6, id: \.self) { i in
                let angle  = Double(i) * 60.0 + 15.0
                let rad    = angle * .pi / 180.0
                let dist: CGFloat = 190
                RoundedRectangle(cornerRadius: 1)
                    .fill(Color.yellow.opacity(lightningOpacity))
                    .frame(width: 3, height: 110)
                    .rotationEffect(.degrees(90.0 - angle))
                    .offset(x: CGFloat(cos(rad)) * dist / 2,
                            y: CGFloat(sin(rad)) * dist / 2)
                // Shorter zigzag segment
                RoundedRectangle(cornerRadius: 1)
                    .fill(Color.yellow.opacity(lightningOpacity * 0.6))
                    .frame(width: 2, height: 60)
                    .rotationEffect(.degrees(90.0 - angle + 25.0))
                    .offset(x: CGFloat(cos(rad)) * dist * 0.65,
                            y: CGFloat(sin(rad)) * dist * 0.65)
            }
        }
    }

    // MARK: - kuma: 15 pink stars burst outward

    private var kumaStars: some View {
        ZStack {
            ForEach(0..<15, id: \.self) { i in
                let p = Self.kumaParticles[i]
                Image(systemName: i % 3 == 0 ? "heart.fill" : "star.fill")
                    .font(.system(size: p.size))
                    .foregroundStyle((i % 4 == 0 ? Color.pink : Color.pink.opacity(0.75))
                        .opacity(starOpacity))
                    .offset(x: CGFloat(cos(p.a)) * p.dist * starProgress,
                            y: CGFloat(sin(p.a)) * p.dist * starProgress)
            }
            // Central heart pop
            Image(systemName: "heart.fill")
                .font(.system(size: 30))
                .foregroundStyle(Color.pink.opacity(starOpacity * 0.7))
                .scaleEffect(1.0 + starProgress * 0.5)
        }
    }

    // MARK: - porcelain: 8 hairline cracks

    private var porcelainCracks: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                let p   = Self.porcelainParticles[i]
                let rad = p.a * .pi / 180.0
                Rectangle()
                    .fill(Color.white.opacity(crackOpacity))
                    .frame(width: 1.5, height: p.len * crackProgress)
                    .rotationEffect(.degrees(90.0 - p.a))
                    .offset(x: CGFloat(cos(rad)) * p.len * crackProgress / 2,
                            y: CGFloat(sin(rad)) * p.len * crackProgress / 2)
            }
        }
    }

    // MARK: - polkadot: 3 staggered colorful dot-rings (behind image)

    private var polkadotRipples: some View {
        ZStack {
            // Ring 1: 8 dots
            ForEach(0..<8, id: \.self) { i in
                let a = Double(i) * 45.0 * .pi / 180.0
                Circle()
                    .fill(Self.dotColors[i].opacity(ripple1Opacity))
                    .frame(width: 14, height: 14)
                    .offset(x: CGFloat(cos(a)) * 100 * ripple1Scale,
                            y: CGFloat(sin(a)) * 100 * ripple1Scale)
            }
            // Ring 2: 10 dots
            ForEach(0..<10, id: \.self) { i in
                let a = (Double(i) * 36.0 + 18.0) * .pi / 180.0
                Circle()
                    .fill(Self.dotColors[i + 2].opacity(ripple2Opacity))
                    .frame(width: 12, height: 12)
                    .offset(x: CGFloat(cos(a)) * 100 * ripple2Scale,
                            y: CGFloat(sin(a)) * 100 * ripple2Scale)
            }
            // Ring 3: 12 dots
            ForEach(0..<12, id: \.self) { i in
                let a = (Double(i) * 30.0 + 10.0) * .pi / 180.0
                Circle()
                    .fill(Self.dotColors[i % 12].opacity(ripple3Opacity))
                    .frame(width: 10, height: 10)
                    .offset(x: CGFloat(cos(a)) * 100 * ripple3Scale,
                            y: CGFloat(sin(a)) * 100 * ripple3Scale)
            }
        }
    }

    // MARK: - Base animations

    private func animateKick() {
        Task { @MainActor in
            // 3D tilt impact: snap to 15°, animate back to 5°
            yTilt = 15.0
            withAnimation(.easeOut(duration: 0.08)) { beatScale = 1.3 }
            try? await Task.sleep(for: .milliseconds(16))
            withAnimation(.easeOut(duration: 0.22)) { yTilt = 5.0 }
            try? await Task.sleep(for: .milliseconds(80))
            withAnimation(.easeIn(duration: 0.12)) { beatScale = 1.0 }
        }
        switch model.avatarIndex {
        case 0: animateDiamond()
        case 3: animatePunk()
        default: break
        }
    }

    private func animateSnare() {
        flashOpacity = 0.88
        withAnimation(.easeOut(duration: 0.15)) { flashOpacity = 0.0 }
        switch model.avatarIndex {
        case 1: animateVisualKei()
        case 4: animateKuma()
        default: break
        }
    }

    private func animateHihat() {
        // X-axis 3D rock (forward/back) instead of screen offset
        Task { @MainActor in
            withAnimation(.easeOut(duration: 0.06))   { xTilt =  18 }
            try? await Task.sleep(for: .milliseconds(70))
            withAnimation(.easeInOut(duration: 0.10)) { xTilt = -18 }
            try? await Task.sleep(for: .milliseconds(105))
            withAnimation(.easeIn(duration: 0.07))    { xTilt =   0 }
        }
        switch model.avatarIndex {
        case 2: animateStand()
        case 5: animatePorcelain()
        default: break
        }
    }

    private func animateRide() {
        ringScale = 0.85; ringOpacity = 0.80
        withAnimation(.easeOut(duration: 0.60)) { ringScale = 3.0; ringOpacity = 0.0 }
        if model.avatarIndex == 6 { animatePolkadot() }
    }

    private func animateAvatarSwitch() {
        // Y-axis 360° spin + pop-in from scale 0
        spinAngle = 0; popScale = 0.0
        withAnimation(.easeInOut(duration: 0.45)) { spinAngle = 360 }
        withAnimation(.easeOut(duration: 0.28))   { popScale  = 1.0 }
    }

    // MARK: - Character-specific animations

    // diamond: kick → 20 shards scatter
    private func animateDiamond() {
        fragProgress = 0; fragOpacity = 1.0
        withAnimation(.easeOut(duration: 0.50)) { fragProgress = 1.0 }
        withAnimation(.easeIn(duration: 0.30).delay(0.22)) { fragOpacity = 0.0 }
    }

    // visualkei: snare → 3-ring mandala spins & expands
    private func animateVisualKei() {
        mandalaOpacity = 1.0; mandalaRot = 0
        mandalaScale2 = 1.0; mandalaScale3 = 1.0
        withAnimation(.linear(duration: 0.55)) {
            mandalaRot = 180; mandalaScale2 = 1.65; mandalaScale3 = 2.10
        }
        withAnimation(.easeIn(duration: 0.30).delay(0.28)) { mandalaOpacity = 0.0 }
    }

    // stand: hihat → 12 threads extend then retract
    private func animateStand() {
        Task { @MainActor in
            threadProgress = 0; threadOpacity = 0.90
            withAnimation(.easeOut(duration: 0.14)) { threadProgress = 1.0 }
            try? await Task.sleep(for: .milliseconds(220))
            withAnimation(.easeIn(duration: 0.18)) { threadOpacity = 0.0 }
            try? await Task.sleep(for: .milliseconds(180))
            threadProgress = 0
        }
    }

    // punk: kick → red flash + yellow lightning + big shake
    private func animatePunk() {
        redOpacity = 0.65
        withAnimation(.easeOut(duration: 0.14)) { redOpacity = 0.0 }
        lightningOpacity = 0.90
        withAnimation(.easeOut(duration: 0.22)) { lightningOpacity = 0.0 }
        Task { @MainActor in
            withAnimation(.easeOut(duration: 0.04))   { punkShake =  28 }
            try? await Task.sleep(for: .milliseconds(45))
            withAnimation(.easeInOut(duration: 0.06)) { punkShake = -28 }
            try? await Task.sleep(for: .milliseconds(65))
            withAnimation(.easeInOut(duration: 0.05)) { punkShake =  14 }
            try? await Task.sleep(for: .milliseconds(50))
            withAnimation(.easeIn(duration: 0.04))    { punkShake =   0 }
        }
    }

    // kuma: snare → 15 stars + hearts bounce out
    private func animateKuma() {
        starProgress = 0; starOpacity = 1.0
        withAnimation(.spring(response: 0.38, dampingFraction: 0.42)) { starProgress = 1.0 }
        withAnimation(.easeIn(duration: 0.30).delay(0.25)) { starOpacity = 0.0 }
    }

    // porcelain: hihat → 8 cracks appear then dissolve
    private func animatePorcelain() {
        Task { @MainActor in
            crackProgress = 0; crackOpacity = 0.85
            withAnimation(.easeOut(duration: 0.13)) { crackProgress = 1.0 }
            try? await Task.sleep(for: .milliseconds(330))
            withAnimation(.easeIn(duration: 0.24)) { crackOpacity = 0.0 }
            try? await Task.sleep(for: .milliseconds(240))
            crackProgress = 0
        }
    }

    // polkadot: ride → 3 staggered dot-rings expand (0.13s apart)
    private func animatePolkadot() {
        Task { @MainActor in
            ripple1Scale = 0.3; ripple1Opacity = 0.95
            withAnimation(.easeOut(duration: 0.70)) { ripple1Scale = 2.8; ripple1Opacity = 0.0 }
            try? await Task.sleep(for: .milliseconds(130))
            ripple2Scale = 0.3; ripple2Opacity = 0.80
            withAnimation(.easeOut(duration: 0.65)) { ripple2Scale = 2.4; ripple2Opacity = 0.0 }
            try? await Task.sleep(for: .milliseconds(130))
            ripple3Scale = 0.3; ripple3Opacity = 0.60
            withAnimation(.easeOut(duration: 0.60)) { ripple3Scale = 2.0; ripple3Opacity = 0.0 }
        }
    }
}
