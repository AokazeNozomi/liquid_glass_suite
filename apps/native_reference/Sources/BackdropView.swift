import SwiftUI

struct BackdropView: View {
    let backdrop: BenchmarkBackdrop

    var body: some View {
        switch backdrop {
        case .spectrum:
            LinearGradient(
                colors: [
                    Color(.sRGB, red: 0x23 / 255.0, green: 0x44 / 255.0, blue: 0x85 / 255.0, opacity: 1),
                    Color(.sRGB, red: 0x72 / 255.0, green: 0xCA / 255.0, blue: 0xCA / 255.0, opacity: 1),
                    Color(.sRGB, red: 0xFF / 255.0, green: 0xBF / 255.0, blue: 0x87 / 255.0, opacity: 1),
                    Color(.sRGB, red: 0xA1 / 255.0, green: 0x55 / 255.0, blue: 0x85 / 255.0, opacity: 1),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

        case .grid:
            ZStack {
                Color(.sRGB, red: 0x89 / 255.0, green: 0x98 / 255.0, blue: 0xAC / 255.0, opacity: 1)
                Canvas { context, size in
                    let lineColor = Color(
                        .sRGB,
                        red: 0xC3 / 255.0,
                        green: 0xE8 / 255.0,
                        blue: 0xF3 / 255.0,
                        opacity: 0x7F / 255.0
                    )
                    let interval: CGFloat = 80
                    let divisions = 2
                    let subdivisions = 5
                    let step = interval / CGFloat(divisions * subdivisions)

                    var x: CGFloat = 0
                    var ix = 0
                    while x <= size.width {
                        let width: CGFloat
                        if ix % (divisions * subdivisions) == 0 {
                            width = 1.0
                        } else if ix % subdivisions == 0 {
                            width = 0.5
                        } else {
                            width = 0.25
                        }
                        var path = Path()
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x, y: size.height))
                        context.stroke(path, with: .color(lineColor), lineWidth: width)
                        ix += 1
                        x = CGFloat(ix) * step
                    }

                    var y: CGFloat = 0
                    var iy = 0
                    while y <= size.height {
                        let width: CGFloat
                        if iy % (divisions * subdivisions) == 0 {
                            width = 1.0
                        } else if iy % subdivisions == 0 {
                            width = 0.5
                        } else {
                            width = 0.25
                        }
                        var path = Path()
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: size.width, y: y))
                        context.stroke(path, with: .color(lineColor), lineWidth: width)
                        iy += 1
                        y = CGFloat(iy) * step
                    }
                }
            }
            .ignoresSafeArea()

        case .paper:
            Color.white
                .ignoresSafeArea()

        case .ink:
            Color.black
                .ignoresSafeArea()

        case .cyan:
            Color(.sRGB, red: 0x72 / 255.0, green: 0xCA / 255.0, blue: 0xCA / 255.0, opacity: 1)
                .ignoresSafeArea()
        }
    }
}
