import SwiftUI
import Foundation
@main struct DaymarkApp: App {
 var body: some Scene { WindowGroup { Planner() } }
}
struct Planner:View {
 #if os(iOS)
 @Environment(\.scenePhase) var phase
 #endif
 @State var book=Book.load()
 @State var day=today()
 @State var tab=0
 @State var input=""
 @State var draft=Block()
 @State var edit=false
 @State var confirm=false
 @State var lens=Lens()
 @State var search=""
 @State var note=""
 @State var events:[String]=[]
 @State var showEvents=false
 @State var timeText=""
 @State var lengthText=""
 @State var leadText=""
 var active:Bool {lens.mode != 0 || !lens.query.isEmpty || lens.cap>0 || !search.isEmpty}
 func list(_ d:Date)->[Block] {
 book.tasks.filter{$0.occurs(d) && lens.accepts($0,d) && (search.isEmpty || $0.name.lowercased().contains(search.lowercased()))}.sorted{$0.start<$1.start}
 }
 var tasks:[Block]{list(day)}
 func select(_ d:Date){
 day=d
 events=[]
 #if os(iOS)
 if showEvents {readEvents(d)}
 #endif
 }
 func save(){
 #if os(iOS)
 persist()
 #endif
 }
 func clear(){lens=Lens();search=""}
 func add(_ t:Block){
 guard !t.name.split(separator:" ").isEmpty else{return}
 var value=t
 if value.rule==2 {while !(2...6).contains(part(value.day,.weekday)){value.day=shift(value.day,1)}}
 #if os(iOS)
 if value.eventID != nil {
  if value.rule != 0 {note="Unlink Calendar before making this task repeat.";return}
  do {try updateLinked(value)} catch {note="Could not update Calendar. Unlink or check permissions.";return}
 }
 #endif
 book.tasks.removeAll{$0.id==value.id}
 book.tasks.append(value)
 if !existing || !edit || !value.occurs(day){select(value.day)}
 if !lens.accepts(value,day) || !search.isEmpty {clear()}
 input="";edit=false;tab=0;confirm=false;note=""
 #if os(iOS)
 if showEvents {readEvents(day)}
 #endif
 save()
 }
 func open(_ t:Block){
 draft=t;timeText=clock(t.start);lengthText=String(t.length);leadText=t.alert<0 ? "":String(t.alert)
 edit=true;confirm=false;note=""
 }
 func toggle(_ t:Block){
 guard let index=book.tasks.firstIndex(where:{$0.id==t.id}) else{return}
 if t.completed.contains(day){book.tasks[index].completed.removeAll{$0==day}}
 else {book.tasks[index].completed.append(day)}
 save()
 }
 var body: some View {
 VStack(spacing:0){
 if edit {editor}
 else {
 ScrollView {
 VStack(alignment:.leading,spacing:18){
 header
 if tab==2 {filters}
 else {
 if tab==1 {month} else {week;banner}
 capture
 if active {Button("Clear filter · "+lens.title){clear()}.foregroundColor(sea)}
 if !note.isEmpty {Text(note).font(.footnote)}
 agenda
 }
 }.padding(.horizontal,20).padding(.vertical,18)
 }
 Divider()
 HStack {
 nav(0,"Day","list.bullet")
 nav(1,"Calendar","calendar")
 nav(2,"Filters","line.3.horizontal.decrease.circle")
 }.padding(.vertical,10)
 }
 }.frame(maxWidth:.infinity,maxHeight:.infinity).background(paper.ignoresSafeArea()).foregroundColor(ink).buttonStyle(.plain)
 #if os(iOS)
 .preferredColorScheme(.light)
 .onChange(of:phase,initial:true){ _,next in if next == .active {refreshLinked();persist();select(day)} }
 #endif
 }
 func nav(_ n:Int,_ title:String,_ icon:String)->some View {
 Button {tab=n;if n==0 {select(today())}} label:{
 VStack(spacing:5){Image(systemName:icon).font(.title2);Text(title).font(.caption).bold()}
 .foregroundColor(tab==n ? sea:muted).frame(maxWidth:.infinity).frame(height:52).background(tab==n ? mist:Color.clear).cornerRadius(18)
 }.padding(.horizontal,6)
 }
 var header:some View {
 HStack {
 VStack(alignment:.leading,spacing:4){
 Text("DAYMARK").font(.caption).bold().foregroundColor(sea)
 Text(tab==2 ? "Filters" : tab==1 ? "Calendar" : day==today() ? "Today" : day==shift(today(),1) ? "Tomorrow":days[part(day,.weekday)-1]).font(.system(size:35,weight:.bold,design:.rounded))
 }
 Spacer()
 if tab != 2 {
 Button {if day==today(){tab=tab==1 ? 0:1}else{select(today())}} label:{
 Text(day==today() ? months[part(day,.month)-1]+" "+String(part(day,.day)) : "Today").bold().font(.subheadline).padding(13).background(mist).cornerRadius(24)
 }
 }
 }
 }
 func arrow(_ left:Bool,_ action:@escaping ()->Void)->some View{
 Button(action:action){Image(systemName:left ? "chevron.left":"chevron.right").frame(width:30,height:44)}.accessibilityLabel(left ? "Previous":"Next")
 }
 func cell(_ d:Date,_ full:Bool)->some View {
 Button {select(d);if full {tab=0}} label:{
 VStack(spacing:5){
 if !full {Text(String(days[part(d,.weekday)-1].prefix(1))).font(.caption)}
 Text(String(part(d,.day))).font(.system(size:16,weight:.semibold))
 Circle().fill(list(d).isEmpty ? Color.clear : d==day ? peach:sea).frame(width:5,height:5)
 }.frame(maxWidth:.infinity).frame(height:full ? 42:66).foregroundColor(d==day ? .white:ink).background(d==day ? sea:Color.clear).cornerRadius(18)
 }.accessibilityLabel(label(d))
 }
 var week:some View {
 let first=shift(day,1-part(day,.weekday))
 return HStack(spacing:0){
 arrow(true){select(shift(day,-7))}
 ForEach(0..<7,id:\.self){i in cell(shift(first,i),false)}
 arrow(false){select(shift(day,7))}
 }
 }
 var month:some View {
 let first=shift(day,1-part(day,.day))
 let offset=part(first,.weekday)-1
 return VStack(spacing:3){
 HStack{
 arrow(true){select(shift(first,-1))}
 Spacer()
 Text(months[part(day,.month)-1]+" "+String(part(day,.year))).bold()
 Spacer()
 arrow(false){select(shift(first,32-part(shift(first,31),.day)))}
 }
 HStack(spacing:0){ForEach(days,id:\.self){s in Text(s).font(.caption).frame(maxWidth:.infinity)}}
 ForEach(0..<6,id:\.self){r in
 HStack(spacing:0){ForEach(0..<7,id:\.self){k in
 let date=shift(first,r*7+k-offset)
 if part(date,.month)==part(day,.month){cell(date,true)} else {Color.clear.frame(maxWidth:.infinity).frame(height:42)}
 }}
 }
 #if os(iOS)
 Button(showEvents ? "Hide iPhone calendars":"Show iPhone calendars"){showEvents.toggle();select(day)}.padding(9)
 #endif
 }
 }
 var banner:some View {
 let total=tasks.reduce(0){$0+$1.length}
 return ZStack(alignment:.topLeading){
 Hills().frame(height:156)
 VStack(alignment:.leading,spacing:4){
 Text(duration(total)).font(.system(size:32,weight:.bold,design:.rounded))
 Text(tasks.isEmpty ? "Time planned" : "Planned · "+String(tasks.filter{$0.completed.contains(day)}.count)+"/"+String(tasks.count)+" done").font(.subheadline).bold()
 }.padding(15)
 }.frame(height:156).cornerRadius(24)
 }
 var capture:some View {
 let next=parse(input,day)
 return VStack(alignment:.leading,spacing:8){
 HStack{
 TextField("Add a task…",text:$input).onSubmit{add(parse(input,day))}.frame(maxWidth:.infinity)
 Button {open(next)} label:{Image(systemName:"slider.horizontal.3").frame(width:36,height:46)}.accessibilityLabel("Schedule task")
 Button {if input.isEmpty{open(next)}else{add(next)}} label:{Image(systemName:"plus").font(.title2).foregroundColor(.white).frame(width:46,height:46).background(sea).cornerRadius(16)}.accessibilityLabel("Add task")
 }.padding(.leading,16).padding(7).background(Color.white).cornerRadius(20).overlay(RoundedRectangle(cornerRadius:20).stroke(mist,lineWidth:1))
 if !input.isEmpty {Text(next.name+" · "+label(next.day)+" · "+next.range+" · "+repeats[next.rule]+(next.alert<0 ? "":" · "+next.reminder)).font(.caption).foregroundColor(sea)}
 }
 }
 var agenda:some View {
 VStack(alignment:.leading,spacing:12){
 HStack{Text("Agenda").font(.title2).bold();Spacer();Text(label(day)).font(.subheadline).foregroundColor(muted)}
 ForEach(Array(events.indices),id:\.self){i in Text(events[i]).padding(10).background(mist).cornerRadius(12)}
 if tasks.isEmpty {
 VStack(spacing:9){
 Text(active ? "No matches":"Your day is open").font(.headline)
 Text(active ? "Clear the filter to see all tasks.":"Try “Walk every Monday at 8am for 30m”").font(.subheadline).foregroundColor(muted).multilineTextAlignment(.center)
 }.frame(maxWidth:.infinity).padding(.vertical,35)
 }
 ForEach(tasks){t in row(t)}
 }
 }
 func row(_ t:Block)->some View{
 let done=t.completed.contains(day)
 let conflict=tasks.contains{$0.id != t.id && $0.start<t.start+t.length && t.start<$0.start+$0.length}
 return HStack(spacing:6){
 Button{toggle(t)}label:{Image(systemName:done ? "checkmark.circle.fill":"circle").font(.title2).foregroundColor(sea).frame(width:44,height:54)}.accessibilityLabel(done ? "Reopen":"Complete")
 Button{open(t)}label:{
 VStack(alignment:.leading,spacing:5){
 Text(t.name).bold().strikethrough(done)
 Text(t.range+" · "+duration(t.length)).font(.subheadline)
 if t.rule>0 || t.alert>=0 {Text(repeats[t.rule]+(t.alert<0 ? "":" · Alert "+t.reminder)).font(.caption).foregroundColor(sea)}
 if conflict {Text("Time overlap").font(.caption).bold().foregroundColor(.orange)}
 }.frame(maxWidth:.infinity,alignment:.leading)
 }
 }.padding(9).background(Color.white).cornerRadius(17)
 }
}
