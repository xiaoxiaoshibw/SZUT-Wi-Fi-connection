import AppKit
let img = NSImage(size:NSSize(width:1024,height:1024))
img.lockFocus()
let path = NSBezierPath(roundedRect:NSRect(x:100,y:100,width:824,height:824),xRadius:185,yRadius:185)
NSGradient(starting:NSColor.systemBlue,ending:NSColor.systemTeal)!.draw(in:path,angle:65)
let symbol = NSImage(systemSymbolName:"wifi",accessibilityDescription:nil)!.withSymbolConfiguration(.init(paletteColors:[.white]))!
symbol.draw(in:NSRect(x:220,y:285,width:584,height:454))
img.unlockFocus()
try NSBitmapImageRep(data:img.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"work/icon.png"))
