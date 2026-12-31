import SwiftUI
import Observation
@MainActor @Observable final class FitStore {
    private(set) var journal=Journal()
    var error:String?
    var readOnly=false
    private let file:URL
    init(){
        let folder=FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("fitfood-community",isDirectory:true)
        file=folder.appendingPathComponent("journal.json")
        do {
            try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true,attributes:[.protectionKey:FileProtectionType.complete])
            var f=folder;var v=URLResourceValues();v.isExcludedFromBackup=true;try f.setResourceValues(v)
            if FileManager.default.fileExists(atPath:file.path){journal=try JSONDecoder().decode(Journal.self,from:Data(contentsOf:file))}
        }catch{readOnly=true;self.error="Could not load the journal. Existing data has not been overwritten."}
    }
    func update(_ body:(inout Journal)->Void){
        guard !readOnly else{return}
        var next=journal;body(&next)
        do{try JSONEncoder().encode(next).write(to:file,options:[.atomic,.completeFileProtection]);journal=next}
        catch{self.error="Could not save. Your previous data is unchanged."}
    }
    func day(_ key:String,_ body:(inout DayLog)->Void){update{j in var l=j.day(key);body(&l);j.days[key]=l}}
}
@main struct FitApp:App {
    @State private var store=FitStore()
    @State private var ai=ChatGPTConnection()
    var body: some Scene {
        WindowGroup {RootView().environment(store).environment(ai).environment(\.locale,Locale(identifier:"en_US")).preferredColorScheme(.dark)}
    }
}
enum Area:String,CaseIterable {case menu,food,workout
    var title:String{switch self{case .menu:"fitfood";case .food:"Nutrition";case .workout:"Workouts"}}
    var accent:Color{switch self{case .menu:Color(hex:0xCF3741);case .food:Color(hex:0xC5A677);case .workout:Color(hex:0xFFAB49)}}
    var background:Color{switch self{case .menu:Color(hex:0x24272A);case .food:Color(hex:0x23201D);case .workout:Color(hex:0x252829)}}
    var surface:Color{switch self{case .menu:Color(hex:0x303437);case .food:Color(hex:0x30251D);case .workout:Color(hex:0x343938)}}
    var secondary:Color{switch self{case .menu:Color(hex:0xB9BDBF);case .food:Color(hex:0xD4C0AA);case .workout:Color(hex:0xB8BDB8)}}
}
extension Color {init(hex:UInt32){self.init(red:Double((hex>>16)&255)/255,green:Double((hex>>8)&255)/255,blue:Double(hex&255)/255)}}
func number(_ d:Double)->String{d.formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier:"en_US")))}
struct Card<Content:View>:View {
    var area:Area; @ViewBuilder var content:Content
    var body:some View{content.padding(16).frame(maxWidth:.infinity,alignment:.leading).background(area.surface.gradient,in:RoundedRectangle(cornerRadius:20)).overlay(RoundedRectangle(cornerRadius:20).strokeBorder(area.accent.opacity(0.20),lineWidth:1))}
}
struct PrimaryButton:View {
    var title:String;var icon:String?=nil;var area:Area;var action:()->Void
    var body:some View {Button(action:action){HStack{if let icon{Image(systemName:icon)};Text(title).fontWeight(.semibold)}.frame(maxWidth:.infinity).padding(.vertical,14).foregroundStyle(Color.black).background(area.accent,in:RoundedRectangle(cornerRadius:15))}.buttonStyle(.plain)}
}
struct RootView:View {
    @Environment(FitStore.self) private var store
    @State private var area:Area = .menu
    @State private var selection:Date = Date()
    @State private var showSettings=false
    var body:some View {
        VStack(spacing:0){
            HStack{
                if area != .menu{Button{area = .menu}label:{Image(systemName:"chevron.left").font(.title2).frame(width:44,height:44)}}
                VStack(alignment:.leading,spacing:4){Text(area.title).font(.system(size:36,weight:.light));Text(area == .menu ? "DISCIPLINE · PROGRESS" : "PERSONAL JOURNAL").font(.caption2.weight(.semibold)).tracking(3).foregroundStyle(area.accent)}
                Spacer()
                Button{showSettings=true}label:{Image(systemName:"slider.horizontal.3").frame(width:44,height:44)}
            }.padding(.horizontal,20).padding(.vertical,12)
            if area == .menu {MenuScreen{area=$0}}
            else {
                if area == .food {DateStrip(selection:$selection,area:area).padding(.horizontal,16);NutritionScreen(date:selection)} else{WorkoutScreen(date:$selection)}
            }
        }.foregroundStyle(Color(hex:0xF5F1EB)).frame(maxWidth:.infinity,maxHeight:.infinity).background(area.background.ignoresSafeArea()).tint(area.accent)
        .sheet(isPresented:$showSettings){SettingsScreen().environment(store)}
        .alert("fitfood",isPresented:Binding(get:{store.error != nil},set:{if !$0{store.error=nil}})){Button("OK"){store.error=nil}}message:{Text(store.error ?? "")}
    }
}
struct MenuScreen:View {
    var select:(Area)->Void
    var body:some View{ScrollView{VStack(alignment:.leading,spacing:18){
        VStack(alignment:.leading,spacing:10){Text("YOUR BODY.").font(.system(size:40,weight:.thin)).tracking(1);Text("YOUR RULES.").font(.system(size:33,weight:.light)).foregroundStyle(.white.opacity(0.85));Capsule().fill(Area.menu.accent).frame(width:64,height:4);Text("Nutrition and strength, together.").foregroundStyle(Area.menu.secondary)}.padding(.vertical,25)
        menuCard(.workout,"dumbbell.fill","Weights, sets, progress")
        menuCard(.food,"fork.knife","Meal plans and actual macros")
        Text("Your workouts and meals stay on your device.").font(.footnote).foregroundStyle(.secondary).padding(.top,12)
    }.padding(20)}}
    func menuCard(_ area:Area,_ image:String,_ text:String)->some View{Button{select(area)}label:{HStack(spacing:18){Image(systemName:image).font(.system(size:32,weight:.light)).foregroundStyle(area.accent).frame(width:60);VStack(alignment:.leading,spacing:9){Text(area.title).font(.title2.weight(.medium));Text(text).font(.subheadline).foregroundStyle(area.secondary)};Spacer();Image(systemName:"chevron.right").foregroundStyle(area.accent)}.padding(22).background(LinearGradient(colors:[area.surface,area.background],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:22)).overlay(RoundedRectangle(cornerRadius:22).strokeBorder(area.accent.opacity(0.45),lineWidth:1))}.buttonStyle(.plain)}
}
struct DateStrip:View {
    @Binding var selection:Date;var area:Area
    var body:some View {VStack(spacing:8){
        HStack{Button{if let d=CalendarDay.calendar.date(byAdding:.day,value:-1,to:selection){selection=d}}label:{Image(systemName:"chevron.left").frame(width:44,height:44)};Spacer()
            DatePicker("Date",selection:$selection,displayedComponents:.date).labelsHidden().environment(\.locale,Locale(identifier:"en_US"))
            Spacer();Button{if let d=CalendarDay.calendar.date(byAdding:.day,value:1,to:selection){selection=d}}label:{Image(systemName:"chevron.right").frame(width:44,height:44)}}
        HStack(spacing:6){ForEach(CalendarDay.week(selection),id:\.self){key in if let d=CalendarDay.date(key){let selected=CalendarDay.key(selection)==key;Button{selection=d}label:{VStack(spacing:5){Text(d.formatted(.dateTime.weekday(.abbreviated).locale(Locale(identifier:"en_US")))).font(.caption2);Text(d.formatted(.dateTime.day())).font(.subheadline.weight(.semibold))}.frame(maxWidth:.infinity).padding(.vertical,10).foregroundStyle(selected ? .black:area.secondary).background(selected ? area.accent:area.surface,in:RoundedRectangle(cornerRadius:12))}.buttonStyle(.plain)}}}
    }.padding(.bottom,10)}
}
