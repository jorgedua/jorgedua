import SwiftUI
let ink=Color(red:0.08,green:0.22,blue:0.23)
let sea=Color(red:0.05,green:0.39,blue:0.38)
let muted=Color(red:0.32,green:0.41,blue:0.41)
let paper=Color(red:0.986,green:0.98,blue:0.954)
let mist=Color(red:0.89,green:0.93,blue:0.9)
let peach=Color(red:1,green:0.79,blue:0.58)
struct Hills:View {
 var body: some View {
 Canvas { c,s in
 let x=s.width/360,y=s.height/156
 func poly(_ a:[CGFloat],_ color:Color){
 var p=Path()
 p.move(to:CGPoint(x:a[0]*x,y:a[1]*y))
 for i in stride(from:2,to:a.count,by:2){p.addLine(to:CGPoint(x:a[i]*x,y:a[i+1]*y))}
 p.closeSubpath()
 c.fill(p,with:.color(color))
 }
 let gold=Color(red:1,green:0.59,blue:0.32)
 let jade=Color(red:0.23,green:0.53,blue:0.5)
 c.fill(Path(CGRect(origin:.zero,size:s)),with:.linearGradient(Gradient(colors:[Color(red:1,green:0.91,blue:0.79),peach]),startPoint:.zero,endPoint:CGPoint(x:0,y:s.height)))
 c.fill(Path(ellipseIn:CGRect(x:241*x,y:20*y,width:57*y,height:57*y)),with:.color(gold))
 poly([0,106,72,88,105,93,166,67,185,69,221,48,248,66,266,70,315,40,360,55,360,156,0,156],Color(red:0.9,green:0.63,blue:0.46))
 poly([0,98,60,104,126,76,158,83,209,99,260,78,296,83,360,45,360,156,0,156],jade)
 poly([0,85,56,96,133,111,225,106,260,99,330,82,360,86,360,156,0,156],sea)
 poly([0,106,264,106,196,113,263,119,228,130,294,156,0,156],Color(red:0.61,green:0.81,blue:0.74))
 poly([125,107,211,107,168,110,203,112,132,112,157,110],peach)
 poly([0,104,60,110,132,115,178,122,86,129,195,156,0,156],ink)
 poly([360,78,327,95,278,113,219,126,184,135,237,156,360,156],ink)
 func pine(_ a:CGFloat,_ b:CGFloat,_ h:CGFloat){
 for k in 0...2 {
 let v=CGFloat(k)
 let w=h*(0.09+v*0.036), top=b-h+h*v*0.21
 poly([a,top,a-w,top+h*0.49,a+w,top+h*0.49],ink)
 }
 poly([a-1,b-h/2,a+1,b-h/2,a+1,b+4,a-1,b+4],ink)
 }
 pine(322,111,66);pine(345,103,89);pine(302,115,43);pine(278,122,27)
 pine(13,122,43);pine(37,120,31);pine(60,124,22)
 for k in 0...2 {
 let a=CGFloat([180,201,211][k]),b=CGFloat([36,24,33][k])
 poly([a,b,a+6,b+2,a+11,b-1,a+6,b+4],ink)
 }
 }
 .accessibilityHidden(true)
 }
}
