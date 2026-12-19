import Speech
import AVFoundation
final class Voice {
 let engine=AVAudioEngine()
 let recognizer=SFSpeechRecognizer(locale:Locale(identifier:"zh-CN"))
 var job:SFSpeechRecognitionTask?
 var active=false
 func end(){
  if active {engine.stop();engine.inputNode.removeTap(onBus:0);active=false}
  job?.cancel();job=nil
 }
 func begin(_ callback:@escaping(String,Bool,String)->Void) {
  SFSpeechRecognizer.requestAuthorization{auth in
   AVCaptureDevice.requestAccess(for:.audio){ok in
    DispatchQueue.main.async{
     guard ok,auth == .authorized else{return callback("",true,"请在系统设置允许麦克风和语音识别")}
     guard let r=self.recognizer,r.isAvailable,r.supportsOnDeviceRecognition else{return callback("",true,"本机中文语音识别不可用，可用系统听写")}
     let req=SFSpeechAudioBufferRecognitionRequest()
     req.requiresOnDeviceRecognition=true
     req.shouldReportPartialResults=true
     let node=self.engine.inputNode
     let format=node.outputFormat(forBus:0)
     guard format.channelCount>0,format.sampleRate>0 else{return callback("",true,"未找到麦克风")}
     node.installTap(onBus:0,bufferSize:1024,format:format){buf,_ in req.append(buf)}
     self.active=true
     do{try self.engine.start()}catch{self.end();return callback("",true,"无法启动录音")}
     self.job=r.recognitionTask(with:req){res,err in
      DispatchQueue.main.async{callback(res?.bestTranscription.formattedString ?? "",res?.isFinal == true || err != nil,err == nil ? "":"请重试或使用系统听写")}
     }
    }
   }
  }
 }
}
