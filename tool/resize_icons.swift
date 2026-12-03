// Cuts assets/icon/*.png (made by tool/make_icon_test.dart) into the sizes the
// iOS, Android and web projects need. Run from the project folder:
//   swift tool/resize_icons.swift
// It only resizes pictures; the Android adaptive icon's XML files are checked in.
import AppKit

let fm = FileManager.default
let root = fm.currentDirectoryPath

func load(_ path: String) -> CGImage {
  guard let data = fm.contents(atPath: "\(root)/\(path)"),
    let rep = NSBitmapImageRep(data: data), let image = rep.cgImage
  else { fatalError("cannot read \(path)") }
  return image
}

/// [source] scaled to a square of [px]. With [backdrop] the result has no
/// transparency at all, which the App Store requires of an iOS icon. [under]
/// is a picture drawn behind it.
func write(
  _ source: CGImage, px: Int, to path: String, backdrop: CGColor? = nil,
  under: CGImage? = nil
) {
  let alpha: CGImageAlphaInfo = backdrop == nil ? .premultipliedLast : .noneSkipLast
  guard let context = CGContext(
    data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: alpha.rawValue)
  else { fatalError("no context") }
  context.interpolationQuality = .high
  let box = CGRect(x: 0, y: 0, width: px, height: px)
  if let backdrop {
    context.setFillColor(backdrop)
    context.fill(box)
  }
  if let under { context.draw(under, in: box) }
  context.draw(source, in: box)
  let rep = NSBitmapImageRep(cgImage: context.makeImage()!)
  let url = URL(fileURLWithPath: "\(root)/\(path)")
  try! fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
  try! rep.representation(using: .png, properties: [:])!.write(to: url)
}

let icon = load("assets/icon/icon.png")
let foreground = load("assets/icon/icon_foreground.png")
let background = load("assets/icon/icon_background.png")
let night = CGColor(red: 0x0C / 255, green: 0x11 / 255, blue: 0x28 / 255, alpha: 1)

// iOS: every size listed in the icon set.
let set = "ios/Runner/Assets.xcassets/AppIcon.appiconset"
let contents = try! JSONSerialization.jsonObject(
  with: fm.contents(atPath: "\(root)/\(set)/Contents.json")!) as! [String: Any]
for image in contents["images"] as! [[String: Any]] {
  guard let name = image["filename"] as? String else { continue }
  let side = Double((image["size"] as! String).split(separator: "x")[0])!
  let scale = Double((image["scale"] as! String).dropLast())!
  write(icon, px: Int((side * scale).rounded()), to: "\(set)/\(name)", backdrop: night)
}

// Android: the icon older phones show, and the adaptive icon's two layers.
for (folder, px) in [("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)] {
  write(icon, px: px, to: "android/app/src/main/res/mipmap-\(folder)/ic_launcher.png")
}
for (folder, px) in [("mdpi", 108), ("hdpi", 162), ("xhdpi", 216), ("xxhdpi", 324), ("xxxhdpi", 432)] {
  write(foreground, px: px, to: "android/app/src/main/res/drawable-\(folder)/ic_launcher_foreground.png")
  write(background, px: px, to: "android/app/src/main/res/drawable-\(folder)/ic_launcher_background.png")
}

// Web: a maskable icon is cropped by the browser, so it gets a full background.
write(icon, px: 192, to: "web/icons/Icon-192.png")
write(icon, px: 512, to: "web/icons/Icon-512.png")
write(foreground, px: 192, to: "web/icons/Icon-maskable-192.png", backdrop: night, under: background)
write(foreground, px: 512, to: "web/icons/Icon-maskable-512.png", backdrop: night, under: background)
write(icon, px: 32, to: "web/favicon.png")
print("icons written")
