import SwiftUI
import AVFoundation
let url = URL(string:"http://127.0.0.1:11547/api/chat")!
let model = "qwen3:1.7b"
let clothes = ["夏日","学院风","职业装","女仆装"]
let files = ["mint","jk","work","maid"]
struct Line: Codable, Identifiable {
 var role:String
 var content:String
 var id=UUID()
 enum CodingKeys:String,CodingKey {case role,content}
}
struct Answer: Decodable {let message:Line}
func chat(_ lines:[Line],_ outfit:Int) async throws -> String {
 let sys = Line(role:"system",content:"你是小圆，桌面AI陪伴助手，穿着"+clothes[outfit]+"。始终用自然口语中文，简短一到三句。记住对话细节，闲聊时直接接话。对方难过时先具体回应他的感受，不急着说教，尊重只想倾诉的要求。不要编造经历、承诺永远陪伴或要求排他关系。")
 var req=URLRequest(url:url,timeoutInterval:90)
 req.httpMethod="POST"
 req.setValue("application/json",forHTTPHeaderField:"Content-Type")
 let msgs=try JSONSerialization.jsonObject(with:JSONEncoder().encode([sys]+Array(lines.suffix(14))))
 req.httpBody=try JSONSerialization.data(withJSONObject:["model":model,"messages":msgs,"think":false,"stream":false,"keep_alive":"60s","options":["num_ctx":4096,"num_predict":240]])
 let (data,_)=try await URLSession.shared.data(for:req)
 return try JSONDecoder().decode(Answer.self,from:data).message.content
}
@MainActor final class Session:ObservableObject {
 @Published var lines=[Line]()
 @Published var input=""
 @Published var outfit=0
 @Published var busy=false
 @Published var voice=true
 @Published var error=false
 @Published var status="正在连接本地模型"
 let speaker=AVSpeechSynthesizer()
 var task:Task<Void,Never>?
 var server:Process?
 func start() async {
  for n in 0..<12 {
   if let (d,_) = try? await URLSession.shared.data(from:url.deletingLastPathComponent().appendingPathComponent("tags")){
    status=String(decoding:d,as:UTF8.self).contains(model) ? "本地对话 · Qwen3":"等待模型下载"
    return
   }
   if n==0 && server?.isRunning != true {
    let p=Process()
    p.executableURL=URL(fileURLWithPath:"/opt/homebrew/bin/ollama")
    p.arguments=["serve"]
    p.environment=ProcessInfo.processInfo.environment.merging(["OLLAMA_HOST":"127.0.0.1:11547"]){_,b in b}
    p.standardError=FileHandle.nullDevice
    try? p.run()
    server=p
   }
   try? await Task.sleep(for:.milliseconds(500))
  }
  status="连接失败 · 点击重试"
 }
 let mic=Voice()
 @Published var listening=false
 @Published var hint=""
 var turn=UUID()
 var silence:Task<Void,Never>?
 func finishMic(){
  turn=UUID()
  silence?.cancel()
  mic.end()
  listening=false
 }
 func dictate(){
  if listening {finishMic();send();return}
  stop()
  let key=turn
  listening=true
  hint=""
  mic.begin{[weak self] words,done,msg in
   guard let self, self.turn==key else {if self?.listening == false {self?.mic.end()};return}
   if !words.isEmpty {self.input=words}
   self.silence?.cancel()
   if done {self.finishMic();self.hint=msg;if msg.isEmpty && !words.isEmpty{self.send()};return}
   self.silence=Task{
    try? await Task.sleep(for:.seconds(1.6))
    guard !Task.isCancelled,self.turn==key else{return}
    self.finishMic();self.send()
   }
  }
 }
 func stop(){
  finishMic()
  task?.cancel()
  busy=false
  speaker.stopSpeaking(at:.immediate)
 }
 func reply(_ s:String){
  lines.append(Line(role:"assistant",content:s))
  if voice {
   let u=AVSpeechUtterance(string:s)
   u.voice=AVSpeechSynthesisVoice(language:"zh-CN")
   u.rate=0.48
   speaker.speak(u)
  }
 }
 func send(){
  let s=input.trimmingCharacters(in:.whitespacesAndNewlines)
  guard !s.isEmpty else{return}
  stop()
  error=false
  input=""
  if lines.count>98 {lines.removeFirst(lines.count-98)};lines.append(Line(role:"user",content:s))
  if ["换","穿","想看"].contains(where:s.contains),let i=[["夏日","吊带"],["学院","jk","制服"],["工作","职业","包臀"],["女仆"]].firstIndex(where:{$0.contains(where:s.lowercased().contains)}) {
    outfit=i
    reply("换好啦，今天就穿"+clothes[i]+"吧。")
    return
  }
  busy=true
  task=Task {
   do {
    let result=try await chat(lines,outfit)
    guard !Task.isCancelled else{return}
    status="本地对话 · Qwen3"
    reply(result)
   } catch {
    guard !Task.isCancelled else{return}
    self.error=true
    input=s
    if lines.last?.role=="user"{lines.removeLast()}
    status="未收到回复 · 点击重连"
   }
   busy=false
  }
 }
}
struct Room:View{
 @StateObject var s=Session()
 @State var desktop=Desktop()
 @State var pinned=false
 @FocusState var focus:Bool
 var body:some View{
 GeometryReader{ g in
 ZStack(alignment:.leading){
 if !pinned { Image(nsImage:NSImage(contentsOf:Bundle.main.url(forResource:files[s.outfit],withExtension:"png")!)!)
 .resizable().scaledToFill().frame(width:g.size.width,height:g.size.height,alignment:.trailing).clipped()
 .id(s.outfit).transition(.opacity).animation(.easeInOut(duration:0.45),value:s.outfit)
 LinearGradient(colors:[.black.opacity(0.68),.black.opacity(0.4),.clear],startPoint:.leading,endPoint:UnitPoint(x:0.69,y:0.5))
 }
 VStack(alignment:.leading,spacing:20){
 HStack{
 Text("小圆").font(.title2.bold())
 Button(s.status){Task{await s.start()}}.font(.caption).foregroundStyle(.mint)
 Spacer()
 Button{
  if pinned {desktop.leave();pinned=false}
  else {pinned=desktop.enter(s.outfit);if !pinned{s.hint="请先退出全屏"}}
 }label:{Image(systemName:pinned ? "macwindow":"desktopcomputer")}.help(pinned ? "返回窗口":"铺到桌面")
 Button{ s.voice.toggle();if !s.voice{s.speaker.stopSpeaking(at:.immediate)} }label:{Image(systemName:s.voice ? "speaker.wave.2":"speaker.slash")}.help("切换朗读")
 Button{ s.stop();s.lines=[];s.input="";s.error=false }label:{Image(systemName:"trash")}.help("清空本次聊天")
 }
 Spacer()
 if s.lines.isEmpty {
 Text("今天过得怎么样？").font(.system(size:29,weight:.medium))
 HStack{ForEach(["有点累，想聊聊","讲个笑话"],id:\.self){q in Button(q){s.input=q;s.send()}.buttonStyle(.bordered)}}
 } else {
 ScrollViewReader{ proxy in
 ScrollView{
 VStack(alignment:.leading,spacing:18){
 ForEach(s.lines){line in
 Text(line.content).font(line.role=="user" ? .body:.title3).foregroundStyle(line.role=="user" ? Color.mint:Color.white).lineSpacing(5).textSelection(.enabled).frame(maxWidth:.infinity,alignment:.leading).id(line.id)
 }
 }.padding(.vertical,6)
 }.defaultScrollAnchor(.bottom).onChange(of:s.lines.count){if let id=s.lines.last?.id{proxy.scrollTo(id,anchor:.bottom)}}
 }
 }
 if !s.hint.isEmpty{Text(s.hint).font(.caption)}
 if s.listening{Text("正在听 · 停顿后发送").foregroundStyle(.mint)}
 if s.busy{Text("正在想怎么回答…").foregroundStyle(.mint)}
 if s.error{Text("请检查本地模型后重新发送。").foregroundStyle(.orange)}
 HStack{
 Button{s.dictate()}label:{Image(systemName:s.listening ? "waveform":"mic.fill").foregroundStyle(.mint)}.help("中文语音输入")
 TextField("说点什么…",text:$s.input).textFieldStyle(.plain).focused($focus).onSubmit{s.send()}
 Button{ s.stop() }label:{Image(systemName:"stop.circle")}.help("停止回答和朗读")
 Button{s.send()}label:{Image(systemName:"arrow.up.circle.fill").font(.title2).foregroundStyle(.mint)}
 }.padding(14).background(.ultraThinMaterial,in:Capsule())
 HStack(spacing:10){
 ForEach(0..<4,id:\.self){i in Button{withAnimation{s.outfit=i}}label:{Text(clothes[i]).padding(.horizontal,10).padding(.vertical,7).background(s.outfit==i ? Color.mint.opacity(0.32):.white.opacity(0.1),in:Capsule())}}
 }
 }.buttonStyle(.plain).frame(width:pinned ? g.size.width-44:min(480,g.size.width*0.4)).padding(.horizontal,pinned ? 22:g.size.width*0.05).padding(.vertical,38)
 .background(pinned ? Color.black.opacity(0.54):Color.clear,in:RoundedRectangle(cornerRadius:22))
 }
 }.preferredColorScheme(.dark).frame(minWidth:pinned ? 410:880,minHeight:480)
 .onChange(of:s.outfit){desktop.update(s.outfit)}
 .onDisappear{s.stop();desktop.leave();pinned=false}.task{focus=true;NSApp.activate(ignoringOtherApps:true);await s.start()}
 }
}
@main struct Yuan:App {
 var body:some Scene{Window("小圆",id:"home"){Room()}.defaultSize(width:1120,height:630).windowStyle(.hiddenTitleBar)}
}
