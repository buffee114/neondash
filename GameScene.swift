import AppKit
import SpriteKit

final class GameScene: SKScene {

    // MARK: - Mode

    private enum Mode {
        case start, playing, over, paused
    }

    // MARK: - Constants

    private let groundY: CGFloat = 84
    private let playerSize = CGSize(width: 36, height: 44)
    private let gravity: CGFloat = 1750

    private let cNeon = SKColor(calibratedRed: 0.25, green: 0.63, blue: 0.84, alpha: 1)
    private let cCyan = SKColor(calibratedRed: 0.45, green: 0.82, blue: 0.93, alpha: 1)
    private let cLime = SKColor(calibratedRed: 0.86, green: 1.00, blue: 0.53, alpha: 1)
    private let cAmber = SKColor(calibratedRed: 1.00, green: 0.66, blue: 0.27, alpha: 1)
    private let cRed = SKColor(calibratedRed: 0.95, green: 0.40, blue: 0.20, alpha: 1)
    private let cInk = SKColor(calibratedRed: 0.75, green: 0.82, blue: 0.94, alpha: 1)

    // MARK: - State

    private var mode: Mode = .start
    private var player: SKShapeNode!
    private var velocityY: CGFloat = 0
    private var jumpCount = 0
    private var speed: CGFloat = 300
    private var travelled: CGFloat = 0
    private var score = 0
    private var coinCount = 0
    private var best = UserDefaults.standard.integer(forKey: "neon_best")
    private var lastUpdate: TimeInterval = 0
    private var spawnTimer: CGFloat = 0.9
    private var coinTimer: CGFloat = 1.6

    private var obstacles: [SKShapeNode] = []
    private var coinNodes: [SKShapeNode] = []
    private var cityLayers: [(node: SKNode, factor: CGFloat)] = []

    private var scoreLabel: SKLabelNode!
    private var coinLabel: SKLabelNode!
    private var bestLabel: SKLabelNode!
    private var overlay: SKNode?

    // MARK: - Setup

    override func didMove(to view: SKView) {
        backgroundColor = SKColor(calibratedRed: 0.03, green: 0.04, blue: 0.09, alpha: 1)

        buildBackground()
        buildGround()
        buildPlayer()
        buildHUD()
        showStartOverlay()
    }

    override var acceptsFirstResponder: Bool { true }

    private func buildBackground() {
        let sky = SKSpriteNode(color: SKColor(calibratedRed: 0.06, green: 0.10, blue: 0.22, alpha: 1),
                               size: size)
        sky.position = CGPoint(x: size.width / 2, y: size.height / 2)
        sky.zPosition = -20
        addChild(sky)

        // stars
        for _ in 0..<90 {
            let star = SKShapeNode(circleOfRadius: CGFloat.random(in: 0.4...1.6))
            star.fillColor = SKColor(white: 0.9, alpha: CGFloat.random(in: 0.25...0.8))
            star.strokeColor = .clear
            star.position = CGPoint(x: CGFloat.random(in: 0...size.width),
                                    y: CGFloat.random(in: groundY + 40...size.height - 20))
            star.zPosition = -18
            star.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.fadeAlpha(to: 0.25, duration: Double.random(in: 0.8...2.0)),
                SKAction.fadeAlpha(to: 0.8, duration: Double.random(in: 0.8...2.0))
            ])))
            addChild(star)
        }

        // moon
        let moon = SKShapeNode(circleOfRadius: 22)
        moon.fillColor = SKColor(calibratedRed: 0.92, green: 1.0, blue: 0.69, alpha: 1)
        moon.strokeColor = .clear
        moon.glowWidth = 14
        moon.position = CGPoint(x: size.width - 150, y: size.height - 96)
        moon.zPosition = -17
        addChild(moon)

        // parallax skyline: far / mid / near
        cityLayers = [
            (makeCity(factor: 0.06, color: SKColor(calibratedRed: 0.07, green: 0.10, blue: 0.20, alpha: 1), minH: 90, maxH: 190, step: 90), 0.06),
            (makeCity(factor: 0.12, color: SKColor(calibratedRed: 0.09, green: 0.14, blue: 0.28, alpha: 1), minH: 60, maxH: 150, step: 70), 0.12),
            (makeCity(factor: 0.20, color: SKColor(calibratedRed: 0.12, green: 0.18, blue: 0.36, alpha: 1), minH: 40, maxH: 110, step: 55), 0.20)
        ]
        for layer in cityLayers {
            addChild(layer.node)
        }
    }

    private func makeCity(factor: CGFloat, color: SKColor, minH: CGFloat, maxH: CGFloat, step: CGFloat) -> SKNode {
        let parent = SKNode()
        parent.position = CGPoint(x: 0, y: groundY)
        parent.zPosition = -15 + factor * 10

        let width = size.width
        var x: CGFloat = 0
        while x < width * 2 {
            let h = CGFloat.random(in: minH...maxH)
            let w = step - 14
            let building = SKShapeNode(rectOf: CGSize(width: w, height: h))
            building.fillColor = color
            building.strokeColor = .clear
            building.position = CGPoint(x: x, y: h / 2)
            parent.addChild(building)

            // windows
            var wy = h * 0.2
            while wy < h - 16 {
                var wx = -w / 2 + 8
                while wx < w / 2 - 8 {
                    if Int.random(in: 0...2) == 0 {
                        let win = SKShapeNode(rectOf: CGSize(width: 4, height: 6))
                        win.fillColor = SKColor(calibratedRed: 0.45, green: 0.82, blue: 0.93, alpha: 0.25)
                        win.strokeColor = .clear
                        win.position = CGPoint(x: wx, y: wy - h / 2)
                        building.addChild(win)
                    }
                    wx += 16
                }
                wy += 18
            }
            x += step
        }
        return parent
    }

    private func buildGround() {
        let strip = SKShapeNode(rectOf: CGSize(width: size.width * 2, height: 120))
        strip.fillColor = SKColor(calibratedRed: 0.03, green: 0.05, blue: 0.10, alpha: 1)
        strip.strokeColor = .clear
        strip.position = CGPoint(x: size.width / 2, y: groundY - 60)
        strip.zPosition = -5
        addChild(strip)

        let line = SKShapeNode(rectOf: CGSize(width: size.width * 2, height: 2))
        line.fillColor = cNeon
        line.strokeColor = .clear
        line.glowWidth = 6
        line.position = CGPoint(x: size.width / 2, y: groundY)
        line.zPosition = -4
        addChild(line)
    }

    private func buildPlayer() {
        player = SKShapeNode(rectOf: playerSize, cornerRadius: 8)
        player.fillColor = cCyan
        player.strokeColor = cCyan
        player.lineWidth = 1
        player.glowWidth = 8
        player.position = CGPoint(x: 150, y: groundY + playerSize.height / 2)
        player.zPosition = 5
        addChild(player)

        let visor = SKShapeNode(rectOf: CGSize(width: playerSize.width - 16, height: 7), cornerRadius: 3)
        visor.fillColor = SKColor(calibratedRed: 0.03, green: 0.05, blue: 0.12, alpha: 0.85)
        visor.strokeColor = .clear
        visor.position = CGPoint(x: 0, y: 6)
        player.addChild(visor)
    }

    private func buildHUD() {
        scoreLabel = makeLabel("00000", size: 30, color: SKColor(white: 0.96, alpha: 1))
        scoreLabel.horizontalAlignmentMode = .left
        scoreLabel.verticalAlignmentMode = .center
        scoreLabel.position = CGPoint(x: 28, y: size.height - 42)
        scoreLabel.zPosition = 20
        addChild(scoreLabel)

        let caption = makeLabel("SCORE", size: 12, color: cInk, bold: false)
        caption.horizontalAlignmentMode = .left
        caption.verticalAlignmentMode = .center
        caption.position = CGPoint(x: 30, y: size.height - 70)
        caption.zPosition = 20
        addChild(caption)

        coinLabel = makeLabel("✦ 0", size: 16, color: cLime)
        coinLabel.horizontalAlignmentMode = .right
        coinLabel.verticalAlignmentMode = .center
        coinLabel.position = CGPoint(x: size.width - 30, y: size.height - 40)
        coinLabel.zPosition = 20
        addChild(coinLabel)

        bestLabel = makeLabel("BEST 00000", size: 12, color: cInk, bold: false)
        bestLabel.horizontalAlignmentMode = .right
        bestLabel.verticalAlignmentMode = .center
        bestLabel.position = CGPoint(x: size.width - 30, y: size.height - 62)
        bestLabel.zPosition = 20
        addChild(bestLabel)
        updateBestLabel()
    }

    private func makeLabel(_ text: String, size: CGFloat, color: SKColor, bold: Bool = true) -> SKLabelNode {
        let font = bold ? "HelveticaNeue-Bold" : "HelveticaNeue"
        let node = SKLabelNode(fontNamed: font)
        node.text = text
        node.fontSize = size
        node.fontColor = color
        return node
    }

    // MARK: - Overlays

    private func dimLayer(_ alpha: CGFloat) -> SKSpriteNode {
        let dim = SKSpriteNode(color: SKColor(red: 0.02, green: 0.03, blue: 0.07, alpha: alpha), size: size)
        dim.position = CGPoint(x: size.width / 2, y: size.height / 2)
        dim.zPosition = 30
        return dim
    }

    private func showStartOverlay() {
        overlay?.removeFromParent()
        let root = SKNode()
        root.zPosition = 31
        root.addChild(dimLayer(0.55))

        let title = makeLabel("NEON DASH", size: 58, color: cLime)
        title.position = CGPoint(x: size.width / 2, y: size.height / 2 + 78)
        root.addChild(title)

        let sub = makeLabel("霓 虹 跃 迁", size: 18, color: cCyan)
        sub.position = CGPoint(x: size.width / 2, y: size.height / 2 + 34)
        root.addChild(sub)

        let hint = makeLabel("SPACE / ↑ / CLICK  JUMP   ·   DOUBLE JUMP IN AIR", size: 14, color: SKColor(white: 0.92, alpha: 0.9), bold: false)
        hint.position = CGPoint(x: size.width / 2, y: size.height / 2 - 16)
        root.addChild(hint)

        let start = makeLabel("PRESS SPACE OR CLICK TO START", size: 18, color: cLime)
        start.position = CGPoint(x: size.width / 2, y: size.height / 2 - 78)
        start.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.35, duration: 0.7),
            SKAction.fadeAlpha(to: 1.0, duration: 0.7)
        ])))
        root.addChild(start)

        let tips = makeLabel("躲开橙红色方块 · 吃下绿色光点 · P 暂停", size: 12, color: cInk, bold: false)
        tips.position = CGPoint(x: size.width / 2, y: size.height / 2 - 120)
        root.addChild(tips)

        addChild(root)
        overlay = root
    }

    private func showGameOver() {
        overlay?.removeFromParent()
        let root = SKNode()
        root.zPosition = 31
        root.addChild(dimLayer(0.68))

        let title = makeLabel("CRASHED", size: 50, color: cRed)
        title.position = CGPoint(x: size.width / 2, y: size.height / 2 + 74)
        root.addChild(title)

        let line = makeLabel("得分 \(score)   ·   光点 \(coinCount)", size: 24, color: .white)
        line.position = CGPoint(x: size.width / 2, y: size.height / 2 + 18)
        root.addChild(line)

        let bestLine = makeLabel("最高分 \(best)", size: 15, color: cInk, bold: false)
        bestLine.position = CGPoint(x: size.width / 2, y: size.height / 2 - 16)
        root.addChild(bestLine)

        let again = makeLabel("PRESS SPACE / CLICK TO RESTART", size: 18, color: cLime)
        again.position = CGPoint(x: size.width / 2, y: size.height / 2 - 74)
        again.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.35, duration: 0.7),
            SKAction.fadeAlpha(to: 1.0, duration: 0.7)
        ])))
        root.addChild(again)

        addChild(root)
        overlay = root
    }

    private func showPauseOverlay() {
        overlay?.removeFromParent()
        let root = SKNode()
        root.zPosition = 31
        root.addChild(dimLayer(0.55))

        let label = makeLabel("PAUSED  ·  PRESS P TO RESUME", size: 24, color: .white)
        label.position = CGPoint(x: size.width / 2, y: size.height / 2)
        root.addChild(label)

        addChild(root)
        overlay = root
    }

    // MARK: - Game flow

    private func startGame() {
        overlay?.removeFromParent()
        overlay = nil

        for node in obstacles { node.removeFromParent() }
        for node in coinNodes { node.removeFromParent() }
        obstacles.removeAll()
        coinNodes.removeAll()

        score = 0
        coinCount = 0
        travelled = 0
        speed = 300
        velocityY = 0
        jumpCount = 0
        spawnTimer = 0.9
        coinTimer = 1.6

        player.position = CGPoint(x: 150, y: groundY + playerSize.height / 2)
        player.zRotation = 0

        updateHUD()
        mode = .playing
        lastUpdate = 0
    }

    private func gameOver() {
        mode = .over
        if score > best {
            best = score
            UserDefaults.standard.set(best, forKey: "neon_best")
            updateBestLabel()
        }
        showGameOver()
    }

    private func jump() {
        switch mode {
        case .start:
            startGame()
        case .over:
            startGame()
        case .playing:
            guard jumpCount < 2 else { return }
            velocityY = jumpCount == 0 ? 640 : 560
            jumpCount += 1
            burst(at: CGPoint(x: player.position.x, y: player.position.y - playerSize.height / 2),
                  color: jumpCount == 1 ? cCyan : cNeon)
        case .paused:
            break
        }
    }

    private func togglePause() {
        switch mode {
        case .playing:
            mode = .paused
            showPauseOverlay()
        case .paused:
            overlay?.removeFromParent()
            overlay = nil
            mode = .playing
            lastUpdate = 0
        default:
            break
        }
    }

    // MARK: - Input

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 49, 126, 13: // space, up, w
            jump()
        case 35: // p
            togglePause()
        case 15: // r
            if mode == .over { startGame() }
        default:
            super.keyDown(with: event)
        }
    }

    override func mouseDown(with event: NSEvent) {
        jump()
    }

    // MARK: - Update

    override func update(_ currentTime: TimeInterval) {
        guard mode == .playing else {
            lastUpdate = currentTime
            return
        }
        if lastUpdate == 0 { lastUpdate = currentTime }
        let dt = min(CGFloat(currentTime - lastUpdate), 0.05)
        lastUpdate = currentTime
        guard dt > 0 else { return }

        speed = 300 + min(420, travelled * 0.012)
        travelled += speed * dt
        score = Int(travelled / 10) + coinCount * 15

        // player physics
        velocityY -= gravity * dt
        player.position.y += velocityY * dt
        let floorY = groundY + playerSize.height / 2
        if player.position.y <= floorY {
            player.position.y = floorY
            velocityY = 0
            jumpCount = 0
        }
        player.zRotation = velocityY > 0 ? 0.08 : -0.08

        // parallax
        for layer in cityLayers {
            layer.node.position.x -= speed * layer.factor * dt
            if layer.node.position.x <= -size.width {
                layer.node.position.x += size.width
            }
        }

        // spawning
        spawnTimer -= dt
        if spawnTimer <= 0 {
            let gap = max(0.55, min(1.15, 1.15 - travelled / 26000))
            spawnTimer = CGFloat.random(in: gap * 0.8...gap * 1.35)
            spawnObstacle()
        }
        coinTimer -= dt
        if coinTimer <= 0 {
            coinTimer = CGFloat.random(in: 1.2...2.4)
            spawnCoin()
        }

        // move obstacles
        var aliveObstacles: [SKShapeNode] = []
        for node in obstacles {
            node.position.x -= speed * dt
            if node.position.x < -60 {
                node.removeFromParent()
            } else {
                aliveObstacles.append(node)
                if node.frame.insetBy(dx: 4, dy: 4).intersects(player.frame.insetBy(dx: 6, dy: 2)) {
                    burst(at: player.position, color: cRed, count: 24)
                    node.removeFromParent()
                    gameOver()
                    return
                }
            }
        }
        obstacles = aliveObstacles.filter { $0.parent != nil }

        // move coins
        var aliveCoins: [SKShapeNode] = []
        for node in coinNodes {
            node.position.x -= speed * dt
            if node.position.x < -30 {
                node.removeFromParent()
            } else {
                aliveCoins.append(node)
                let dx = node.position.x - player.position.x
                let dy = node.position.y - player.position.y
                if dx * dx + dy * dy < 34 * 34 {
                    coinCount += 1
                    score += 15
                    burst(at: node.position, color: cLime, count: 12)
                    node.removeFromParent()
                }
            }
        }
        coinNodes = aliveCoins.filter { $0.parent != nil }

        updateHUD()
    }

    private func spawnObstacle() {
        let height = CGFloat.random(in: 46...88)
        let width = CGFloat.random(in: 26...46)
        let node = SKShapeNode(rectOf: CGSize(width: width, height: height), cornerRadius: 6)
        node.fillColor = cRed
        node.strokeColor = cRed
        node.glowWidth = 6
        node.position = CGPoint(x: size.width + 60, y: groundY + height / 2)
        node.zPosition = 4
        addChild(node)
        obstacles.append(node)
    }

    private func spawnCoin() {
        let node = SKShapeNode(circleOfRadius: 12)
        node.fillColor = cLime
        node.strokeColor = cLime
        node.glowWidth = 8
        node.position = CGPoint(x: size.width + 40, y: CGFloat.random(in: groundY + 90...groundY + 230))
        node.zPosition = 4
        node.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.scale(to: 1.15, duration: 0.5),
            SKAction.scale(to: 1.0, duration: 0.5)
        ])))
        addChild(node)
        coinNodes.append(node)
    }

    private func burst(at point: CGPoint, color: SKColor, count: Int = 10) {
        for _ in 0..<count {
            let dot = SKShapeNode(circleOfRadius: CGFloat.random(in: 1...3))
            dot.fillColor = color
            dot.strokeColor = .clear
            dot.position = point
            dot.zPosition = 8
            addChild(dot)
            let dx = CGFloat.random(in: -90...90)
            let dy = CGFloat.random(in: -40...170)
            dot.run(SKAction.sequence([
                SKAction.group([
                    SKAction.moveBy(x: dx, y: dy, duration: 0.45),
                    SKAction.fadeOut(withDuration: 0.45)
                ]),
                SKAction.removeFromParent()
            ]))
        }
    }

    // MARK: - HUD

    private func updateHUD() {
        scoreLabel.text = String(format: "%05d", score)
        coinLabel.text = "✦ \(coinCount)"
    }

    private func updateBestLabel() {
        bestLabel.text = String(format: "BEST %05d", best)
    }
}
