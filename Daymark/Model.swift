import Foundation
import SwiftUI

let cal = Calendar(identifier:.gregorian)
func today() -> Date { cal.startOfDay(for: Date()) }
func shift(_ d:Date,_ n:Int)->Date { cal.date(byAdding:.day,value:n,to:d) ?? d }
func part(_ d:Date,_ c:Calendar.Component)->Int { cal.component(c,from:d) }
let months = "January February March April May June July August September October November December".split(separator:" ").map(String.init)
let days = ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"]
let repeats = ["Once","Daily","Weekdays","Weekly","Monthly","Yearly"]
func label(_ d:Date)->String { days[part(d,.weekday)-1]+", "+months[part(d,.month)-1]+" "+String(part(d,.day)) }
func two(_ n:Int)->String { (n<10 ? "0":"")+String(n) }
func clock(_ m:Int)->String { two(m/60%24)+":"+two(m%60) }
func duration(_ m:Int)->String { m<60 ? "\(m)m" : "\(m/60)h"+(m%60==0 ? "" : " \(m%60)m") }

struct Block: Codable,Identifiable {
 var id = UUID().uuidString
 var eventID:String?
 var name = ""
 var day = today()
 var start = 540
 var length = 30
 var rule = 0
 var alert = -1
 var completed:[Date] = []
 func occurs(_ d:Date)->Bool {
  if d < day {return false}
  switch rule {
  case 1:return true
  case 2:return (2...6).contains(part(d,.weekday))
  case 3:return part(d,.weekday)==part(day,.weekday)
  case 4,5:return (rule==4 || part(d,.month)==part(day,.month)) && (part(d,.day)==part(day,.day) || (part(shift(d,1),.day)==1 && part(d,.day)<part(day,.day)))
  default:return d==day
  }
 }
 var range:String { clock(start)+" – "+clock(start+length)+(start+length>=1440 ? " +1d":"") }
 var reminder:String { alert<0 ? "Off" : alert==0 ? "At start" : duration(alert)+" before" }
}
struct Lens: Codable,Identifiable {
 var id = UUID().uuidString
 var query = ""
 var mode = 0
 var cap = 0
 var title:String { [query,["All","Open","Done","Repeats","Alerts"][mode],cap==0 ? "" : "≤"+duration(cap)].filter{!$0.isEmpty}.joined(separator:" · ") }
 func accepts(_ t:Block,_ d:Date)->Bool {
  let done = t.completed.contains(d)
  return (query.isEmpty || t.name.lowercased().contains(query.lowercased())) && (cap==0 || t.length<=cap) && [true,!done,done,t.rule>0,t.alert>=0][mode]
 }
}
struct Book: Codable {
 var tasks:[Block] = []
 var views:[Lens] = []
 static func load()->Book {
 #if os(iOS)
 if let data = UserDefaults.standard.data(forKey:"book"), let b = try? JSONDecoder().decode(Book.self,from:data){return b}
 #endif
 return Book()
 }
}
func timeValue(_ raw:String)->Int? {
 let am=raw.hasSuffix("am"), pm=raw.hasSuffix("pm")
 let s=am || pm ? String(raw.dropLast(2)):raw
 let bits=s.split(separator:":")
 guard let first=bits.first,let h=Int(first),bits.count<=2, h >= (am || pm ? 1:0),h <= (am || pm ? 12:23) else{return nil}
 let m=bits.count==2 ? Int(bits[1]) ?? 99 : 0
 guard (0...59).contains(m) else{return nil}
 return (am || pm ? h%12:h)*60+(pm ? 720:0)+m
}
func minutes(_ s:String)->Int? {
 guard let unit=s.last,let n=Int(s.dropLast()),(1...1440).contains(n) else{return nil}
 return unit=="m" ? n : unit=="h" && n<=24 ? n*60:nil
}
func parse(_ raw:String,_ date:Date)->Block {
 var t=Block()
 t.day=date
 let words=raw.split(separator:" ").map(String.init)
 let w=words.map{$0.lowercased()}
 var i=0, title:[String]=[]
 while i<w.count {
  let a=w[i], b=i+1<w.count ? w[i+1]:""
  if a=="today" {t.day=today()}
  else if a=="tomorrow" {t.day=shift(today(),1)}
  else if ["daily","weekdays","weekly","monthly","yearly"].contains(a) {t.rule=repeats.firstIndex{$0.lowercased()==a} ?? 0}
  else if a=="every",let r=["day","weekday","week","month","year"].firstIndex(of:b) {t.rule=r+1;i+=1}
  else if let f=["sunday","monday","tuesday","wednesday","thursday","friday","saturday"].firstIndex(of:a=="every" ? b:a) {
   if a=="every" {t.rule=3;i+=1}
   t.day=shift(date,(f+8-part(date,.weekday))%7)
  }
  else if a=="at",let m=timeValue(b) {t.start=m;i+=1}
  else if a=="remind",let m=minutes(b) {t.alert=m;i+=1}
  else if a=="for",let m=minutes(b) {t.length=m;i+=1}
  else if (a.contains(":") || a.hasSuffix("am") || a.hasSuffix("pm")),let m=timeValue(a) {t.start=m}
  else {title.append(words[i])}
  i+=1
 }
 if t.rule==2 {while !(2...6).contains(part(t.day,.weekday)){t.day=shift(t.day,1)}}
 t.name=title.joined(separator:" ")
 if t.name.isEmpty {t.name=words.joined(separator:" ")}
 return t
}
