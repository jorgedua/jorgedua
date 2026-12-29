#if os(iOS)
import SwiftUI
import UserNotifications
import EventKit

@MainActor
final class Phone {
 static let shared = Phone()
 let store = EKEventStore()
 var scheduling: Task<Void,Never>?
 func schedule(_ tasks:[Block], status:@escaping (String)->Void) {
  scheduling?.cancel()
  scheduling = Task {
   let center=UNUserNotificationCenter.current()
   let enabled=tasks.filter{$0.alert>=0}
   if enabled.isEmpty {center.removeAllPendingNotificationRequests();return}
   do {
    guard try await center.requestAuthorization(options:[.alert,.sound]) else {
     status("Alerts are off. Allow notifications for Daymark in Settings.");return
    }
    if Task.isCancelled {return}
    var queue:[(Date,Block)]=[]
    let now=Date()
    for t in enabled {
     var d=max(today(),t.day)
     var count=0
     for _ in 0..<370 {
      if t.occurs(d), !t.completed.contains(d),
         let start=cal.date(bySettingHour:t.start/60,minute:t.start%60,second:0,of:d) {
       let fire=start.addingTimeInterval(-Double(t.alert*60))
       if fire>now {queue.append((fire,t));count+=1}
      }
      if count>=60 || t.rule==0 {break}
      d=shift(d,1)
     }
    }
    queue.sort{$0.0<$1.0}
    let previous=await center.pendingNotificationRequests()
    if Task.isCancelled {return}
    var keep=Set<String>()
    for (date,t) in queue.prefix(60) {
     if Task.isCancelled {return}
     let content=UNMutableNotificationContent()
     content.title=t.name
     content.body=t.range+" · "+t.reminder
     content.sound = .default
     let trigger=UNCalendarNotificationTrigger(dateMatching:cal.dateComponents([.year,.month,.day,.hour,.minute],from:date),repeats:false)
     let key=t.id+"-"+String(Int(date.timeIntervalSince1970))
     keep.insert(key)
     try await center.add(UNNotificationRequest(identifier:key,content:content,trigger:trigger))
    }
    if Task.isCancelled {return}
    center.removePendingNotificationRequests(withIdentifiers:previous.map{$0.identifier}.filter{!keep.contains($0)})
    status(queue.isEmpty ? "No upcoming alerts. Check the date and reminder time." : "\(keep.count) alerts scheduled. Open Daymark to refresh upcoming alerts.")
   } catch {if !Task.isCancelled {status("Check alerts. "+error.localizedDescription)}}
  }
 }
}

extension Planner {
 func persist(){
  do {UserDefaults.standard.set(try JSONEncoder().encode(book),forKey:"book")}
  catch {note="Could not save changes on this phone.";return}
  Phone.shared.schedule(book.tasks){note=$0}
 }
 func readEvents(_ date:Date){
  Task { @MainActor in
   let store=Phone.shared.store
   do {
    guard try await store.requestFullAccessToEvents() else {showEvents=false;note="Allow Calendar access in Settings.";return}
    guard day==date && showEvents else{return}
    let predicate=store.predicateForEvents(withStart:date,end:shift(date,1),calendars:nil)
    let found=store.events(matching:predicate).sorted{$0.startDate<$1.startDate}
    events=found.map{ e in
     let time=e.isAllDay ? "All day":e.startDate.formatted(date:.omitted,time:.shortened)
     return time+" · "+(e.title ?? "Calendar event")
    }
   }catch{note=error.localizedDescription}
  }
 }
 func refreshLinked(){
  guard EKEventStore.authorizationStatus(for:.event) == .fullAccess else{return}
  let store=Phone.shared.store
  for i in book.tasks.indices {
   guard let key=book.tasks[i].eventID,let event=store.event(withIdentifier:key),
         !event.isAllDay,!event.hasRecurrenceRules,let start=event.startDate,let end=event.endDate else{continue}
   let length=Int(end.timeIntervalSince(start)/60)
   guard (1...1440).contains(length) else{continue}
   let original=book.tasks[i]
   let date=cal.startOfDay(for:start)
   book.tasks[i].day=date
   book.tasks[i].start=part(start,.hour)*60+part(start,.minute)
   book.tasks[i].length=length
   book.tasks[i].name=event.title ?? original.name
   if original.completed.contains(original.day){book.tasks[i].completed=[date]}
  }
 }
 func updateLinked(_ t:Block)throws {
  let store=Phone.shared.store
  guard let id=t.eventID,let e=store.event(withIdentifier:id), !e.hasRecurrenceRules,!e.isAllDay,
        let start=cal.date(bySettingHour:t.start/60,minute:t.start%60,second:0,of:t.day)
  else {throw CocoaError(.fileWriteUnknown)}
  e.title=t.name
  e.startDate=start
  e.endDate=start.addingTimeInterval(Double(t.length*60))
  try store.save(e,span:.thisEvent)
 }
 func exportDay(){
  guard let t=book.tasks.first(where:{$0.id==draft.id}) else{return}
  let target=day
  guard t.rule==draft.rule else{note="Save repeat changes first.";return}
  Task { @MainActor in
   let store=Phone.shared.store
   do {
    guard try await store.requestFullAccessToEvents(),let calendar=store.defaultCalendarForNewEvents else {note="Allow calendar access and select a default calendar in Settings.";return}
    guard let start=cal.date(bySettingHour:t.start/60,minute:t.start%60,second:0,of:target) else{return}
    let end=start.addingTimeInterval(Double(t.length*60))
    let predicate=store.predicateForEvents(withStart:start,end:end,calendars:[calendar])
    if store.events(matching:predicate).contains(where:{$0.title==t.name && $0.startDate==start && $0.endDate==end}) {note="Already in Calendar.";return}
    let event=EKEvent(eventStore:store)
    event.calendar=calendar
    event.title=t.name
    event.startDate=start
    event.endDate=end
    try store.save(event,span:.thisEvent)
    if t.rule==0,let idx=book.tasks.firstIndex(where:{$0.id==t.id}) {
     book.tasks[idx].eventID=event.eventIdentifier
     if draft.id==t.id {draft.eventID=event.eventIdentifier}
     persist()
     note="Linked to "+calendar.title+"."
    } else {note="Copied "+label(target)+" to "+calendar.title+"."}
    if showEvents {readEvents(day)}
   }catch{note=error.localizedDescription}
  }
 }
}
#endif
