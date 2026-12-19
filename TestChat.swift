import Foundation
@main struct TestChat {
 @MainActor static func main() async throws {
 let s=Session()
 s.voice=false
 for (i,text) in ["今天好累，我做了三天的海报又被要求修改。先别给建议，听我说说。","我担心明天又要改，心里很烦。","换上JK制服","换成职业装","想看女仆装","你记得我做了几天的什么东西吗？"].enumerated(){
  s.input=text
  s.send()
  await s.task?.value
  guard !s.error,let last=s.lines.last,last.role=="assistant" else {fatalError("reply failed")}
  if (2...4).contains(i){precondition(s.outfit==i-1)}
  print(last.content)
 }
 precondition(s.lines.count==12)
 }
}
