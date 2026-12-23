// Read only on-screen window IDs and frames. Stage Manager puts a matching
// WindowManager surface immediately in front of each miniaturized window.
import CoreGraphics
import Foundation
let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly,.excludeDesktopElements],0) as? [[String:Any]] ?? []
var cover: CGRect?
for w in windows {
    guard w[kCGWindowLayer as String] as? Int == 0,
          let bounds = w[kCGWindowBounds as String],
          let r = CGRect(dictionaryRepresentation: bounds as! CFDictionary),
          let id = w[kCGWindowNumber as String] as? Int else {continue}
    if w[kCGWindowOwnerName as String] as? String == "WindowManager" {
        cover = r
        continue
    }
    print(id, cover == r ? "mini" : "main", Int(r.midX), Int(r.midY), Int(r.width), Int(r.height))
    cover = nil
}
