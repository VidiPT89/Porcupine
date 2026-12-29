import Foundation

/// The hill where Pico naps on the home screen. No goal can be reached and nothing can hurt him.
enum MenuRoom {
    static func make() -> LevelData {
        var d = LevelData(id: "menu", world: 1, index: 0)
        var turtle = PathTurtle(at: Vec2(-1400, -70))
        turtle.flat(500)
        turtle.ease(500, 40)
        turtle.hill(900, 110)
        turtle.ease(500, -50)
        turtle.flat(500)
        var points = turtle.points
        let last = points[points.count - 1]
        let first = points[0]
        points.append(Vec2(last.x, -900))
        points.append(Vec2(first.x, -900))
        d.chains = [ChainData(points: points, closed: true, material: .grass)]
        d.start = Vec2(50, 82)
        d.goal = Vec2(100_000, 0)
        d.bounds = Rect(minX: -1300, minY: -400, maxX: 1300, maxY: 900)
        d.killY = -2000
        return d
    }
}
