delegate.applicationDidFinishLaunching(Notification(name:NSApplication.didFinishLaunchingNotification))
precondition(delegate.panel.ignoresMouseEvents && delegate.panel.isVisible && !delegate.panel.canBecomeKey)
precondition(delegate.dot.ignoresMouseEvents && delegate.dot.isVisible && !delegate.dot.canBecomeKey)
precondition(delegate.cat.coat == .tabby && delegate.effect.ignoresMouseEvents)
let menu = delegate.item.menu!
print("Menu:",menu.items.map(\.title))
menu.performActionForItem(at:2)
precondition(delegate.paused && !delegate.panel.isVisible && !delegate.dot.isVisible && delegate.fps == 0)
for idx in 3...6 {
    delegate.item.menu!.item(at:idx)!.submenu!.performActionForItem(at:idx == 3 ? 3:2)
}
delegate.item.menu!.performActionForItem(at:2)
precondition(!delegate.paused && delegate.panel.isVisible && delegate.cat.frame.size.width == 88)
precondition(delegate.cat.coat == .silver && delegate.speed == 12 && delegate.distance == 0.85)
delegate.item.menu!.item(at:3)!.submenu!.performActionForItem(at:4)
precondition(delegate.cat.coat == .pie)
delegate.item.menu!.item(at:7)!.submenu!.performActionForItem(at:1)
precondition(!delegate.dot.isVisible && !delegate.showDot)
delegate.toggle()
print("PASS — panels ignore clicks, pause/resume, size, coat, speed, dot and distance menus")
for key in Option.allCases { UserDefaults.standard.removeObject(forKey:key.rawValue) }
UserDefaults.standard.removeObject(forKey:"style")
