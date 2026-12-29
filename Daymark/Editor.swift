import SwiftUI
import Foundation
extension Planner {
 func chip(_ s:String,_ on:Bool,_ action:@escaping ()->Void)->some View{
 Button(action:action){Text(s).font(.subheadline).bold().frame(maxWidth:.infinity).frame(height:42).foregroundColor(on ? .white:ink).background(on ? sea:mist).cornerRadius(13)}
 }
 func field(_ title:String,_ value:Binding<String>)->some View {
 TextField(title,text:value).padding(13).background(Color.white).cornerRadius(14)
 }
 var filters:some View {
 VStack(alignment:.leading,spacing:14){
 field("Words in task name",$lens.query)
 HStack{ForEach(0..<3,id:\.self){i in chip(["All","Open","Done"][i],lens.mode==i){lens.mode=i}}}
 HStack{chip("Repeating",lens.mode==3){lens.mode=3};chip("With alerts",lens.mode==4){lens.mode=4}}
 Text("Maximum duration").bold()
 HStack{ForEach([0,15,30,60],id:\.self){i in chip(i==0 ? "Any":duration(i),lens.cap==i){lens.cap=i}}}
 HStack{
 chip("Reset",false){clear()}
 chip(book.views.contains(where:{$0.title==lens.title}) ? "Saved ✓":"Save view",true){if !book.views.contains(where:{$0.title==lens.title}){lens.id=UUID().uuidString;book.views.append(lens);save()}}
 }
 if !book.views.isEmpty {
 Text("Saved views").font(.headline)
 ForEach(book.views){v in
 HStack{
 chip(v.title,lens.id==v.id && lens.title==v.title){lens=v;search=""}
 Button{book.views.removeAll{$0.id==v.id};save()}label:{Image(systemName:"trash").frame(width:44,height:44)}.accessibilityLabel("Delete view")
 }
 }
 }
 field("Search within this view",$search)
 chip("Show "+String(tasks.count)+" on "+label(day),true){tab=0}
 }
 }
 var existing:Bool {book.tasks.contains{$0.id==draft.id}}
 var editor:some View {
 VStack {
 HStack{
 Button("Cancel"){edit=false;confirm=false}
 Spacer()
 Text(existing ? (draft.rule>0 ? "Edit series":"Edit task"):"New task").font(.headline)
 Spacer()
 Button("Save"){
 guard let m=timeValue(timeText.lowercased()), let l=Int(lengthText),(1...1440).contains(l),let a=Int(leadText.isEmpty ? "-1":leadText),(-1...10080).contains(a),!draft.name.split(separator:" ").isEmpty else {note="Enter a title, valid time, 1–1440 minutes and up to 7 days’ notice.";return}
 draft.start=m;draft.length=l;draft.alert=a;add(draft)
 }.bold().foregroundColor(sea)
 }.padding(.vertical,14)
 ScrollView{
 VStack(alignment:.leading,spacing:14){
 field("Task name",$draft.name)
 HStack{Text("Starts").bold();Spacer();Button("Today"){draft.day=today()}.foregroundColor(sea)}
 HStack{arrow(true){draft.day=shift(draft.day,-1)};Text(label(draft.day)+" "+String(part(draft.day,.year))).frame(maxWidth:.infinity);arrow(false){draft.day=shift(draft.day,1)}}
 HStack{
 VStack(alignment:.leading){Text("Time · 24h").bold();field("09:00",$timeText)}
 VStack(alignment:.leading){Text("Minutes").bold();field("30",$lengthText)}
 }
 HStack{ForEach([15,30,60,90],id:\.self){i in chip(duration(i),lengthText==String(i)){lengthText=String(i)}}}
 Text("Repeat").bold()
 HStack{ForEach(0..<3,id:\.self){i in chip(repeats[i],draft.rule==i){draft.rule=i}}}
 HStack{ForEach(3..<6,id:\.self){i in chip(repeats[i],draft.rule==i){draft.rule=i}}}
 Text("Reminder · minutes before").bold()
 HStack{ForEach([-1,0,10,30],id:\.self){i in
 let value=i<0 ? "":String(i)
 chip(i<0 ? "Off":i==0 ? "At start":duration(i),leadText==value){leadText=value}
 }}
 field("Off",$leadText)
 #if !os(iOS)
 Text("Alerts and calendar access run on iPhone. Preview changes last until reload.").font(.caption).foregroundColor(muted)
 #endif
 if !note.isEmpty {Text(note).foregroundColor(sea)}
 if existing {
 #if os(iOS)
 if draft.eventID != nil {
 Text("Time and title linked to Calendar. Deleting this task leaves the event in Calendar.").font(.caption)
 Button("Unlink Calendar"){draft.eventID=nil;note="Save to unlink."}.padding(10)
 } else {
 Button(draft.rule==0 ? "Link saved task to iPhone Calendar":"Copy this occurrence to Calendar"){exportDay()}.padding(10)
 }
 #endif
 Button(confirm ? "Confirm deletion of entire task":"Delete task"){if confirm{book.tasks.removeAll{$0.id==draft.id};save();edit=false}else{confirm=true}}.foregroundColor(.red).padding(10)
 }
 }
 }
 }.padding(.horizontal,20)
 }
}
