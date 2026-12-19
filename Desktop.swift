import AppKit
@MainActor final class Desktop {
 var background:NSWindow?
 var original:NSRect?
 weak var main:NSWindow?
 func update(_ index:Int){
  guard let bg=background,let file=Bundle.main.url(forResource:files[index],withExtension:"png"),let img=NSImage(contentsOf:file) else{return}
  let view=NSImageView(frame:bg.contentView!.bounds)
  view.wantsLayer=true
  view.layer?.contents=img
  view.layer?.contentsGravity = .resizeAspectFill
  view.layer?.masksToBounds=true
  bg.contentView=view
 }
 func enter(_ index:Int)->Bool{
  guard let win=NSApp.keyWindow,let screen=win.screen,!win.styleMask.contains(.fullScreen) else{return false}
  main=win
  original=win.frame
  let bg=NSWindow(contentRect:screen.frame,styleMask:.borderless,backing:.buffered,defer:false)
  bg.level=NSWindow.Level(rawValue:Int(CGWindowLevelForKey(.desktopWindow))+1)
  bg.ignoresMouseEvents=true
  bg.collectionBehavior=[.canJoinAllSpaces,.stationary,.ignoresCycle]
  bg.isReleasedWhenClosed=false
  background=bg
  update(index)
  bg.orderBack(nil)
  win.isOpaque=false
  win.backgroundColor = .clear
  win.hasShadow=false
  win.minSize=NSSize(width:400,height:420)
  win.contentMinSize=NSSize(width:400,height:420)
  let rect=screen.visibleFrame
  win.setFrame(NSRect(x:rect.minX+32,y:rect.midY-260,width:480,height:520),display:true)
  return true
 }
 func leave(){
  background?.close()
  background=nil
  if let win=main,let frame=original{
   win.backgroundColor = .windowBackgroundColor
   win.isOpaque=true
   win.hasShadow=true
   win.setFrame(frame,display:true)
  }
 }
}
