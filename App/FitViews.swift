import SwiftUI
import UIKit
import PhotosUI
struct NutritionScreen:View {
    @Environment(FitStore.self) private var store
    var date:Date
    private let area=Area.food
    @State private var draft:FoodDraft?
    @State private var deleting:FoodDraft?
    @State private var finalMessage:String?
    var key:String{CalendarDay.key(date)}
    var body:some View {
        let log=store.journal.day(key); let goal=log.target
        ScrollView{VStack(alignment:.leading,spacing:14){
            Card(area:area){Text("DAILY TOTAL").font(.caption.weight(.medium)).tracking(2).foregroundStyle(area.accent)
                HStack(alignment:.firstTextBaseline,spacing:8){Text(number(log.totals.kcal)).font(.system(size:42,weight:.light,design:.rounded));Text(log.hasPlan ? "/ "+number(goal.kcal)+" kcal":"kcal").foregroundStyle(area.secondary)}
                HStack{macro("Protein",log.totals.protein);macro("Fat",log.totals.fat);macro("Carbs",log.totals.carbs)}
                if log.hasPlan {ProgressView(value:max(0,min(log.netCalories/max(1,goal.kcal),1))).tint(area.accent)}
                Text("Exercise: −"+number(log.spentCalories)+" kcal · Net: "+number(log.netCalories)+" kcal").font(.caption).foregroundStyle(area.accent)
                Text(store.journal.verdict(actual:log.netCalories,target:goal.kcal,complete:log.complete)).font(.headline).foregroundStyle(log.complete ? area.accent:area.secondary)
            }
            HStack{Text("PLAN").frame(maxWidth:.infinity,alignment:.leading);Text("EATEN").frame(maxWidth:.infinity,alignment:.leading)}.font(.caption.bold()).tracking(2).foregroundStyle(area.accent)
            ForEach(Seed.mealNames,id:\.self){meal in
                VStack(alignment:.leading,spacing:9){Text(meal).font(.headline)
                    HStack(alignment:.top,spacing:10){
                        VStack(alignment:.leading,spacing:8){
                            ForEach((log.plannedFoods ?? []).filter{$0.meal==meal}){f in
                                let checked=log.checked(f.id.uuidString)
                                Button{store.update{_ = $0.togglePlanItem(f.id.uuidString,on:key)}}label:{HStack(alignment:.top){Image(systemName:checked ? "checkmark.circle.fill":"circle").foregroundStyle(area.accent);foodLabel(f)}.frame(minHeight:40,alignment:.leading)}.buttonStyle(.plain).accessibilityLabel(f.title+(checked ? ", eaten":", not checked")).contextMenu{Button("Edit plan"){draft=FoodDraft(food:f,key:key,planned:true)};Button("Delete",role:.destructive){deleting=FoodDraft(food:f,key:key,planned:true)}}
                            }
                            addButton(meal,planned:true)
                        }.frame(maxWidth:.infinity,alignment:.leading)
                        Rectangle().fill(area.accent.opacity(0.18)).frame(width:1)
                        VStack(alignment:.leading,spacing:8){
                            ForEach(log.foods.filter{$0.meal==meal}){f in Button{draft=FoodDraft(food:f,key:key)}label:{foodLabel(f)}.buttonStyle(.plain).contextMenu{Button("Delete",role:.destructive){deleting=FoodDraft(food:f,key:key)}}}
                            addButton(meal,planned:false)
                        }.frame(maxWidth:.infinity,alignment:.leading)
                    }
                }.padding(13).background(area.surface,in:RoundedRectangle(cornerRadius:17))
            }
            PrimaryButton(title:log.complete ? "Reopen day":"Finish day",icon:log.complete ? "arrow.uturn.backward":"checkmark.circle",area:area){store.day(key){$0.complete.toggle()};if store.error==nil,!log.complete{finalMessage=store.journal.verdict(actual:log.netCalories,target:goal.kcal,complete:true)}}.disabled(!log.hasFood && !log.hasPlan)
            Card(area:area){Text("PLAN / ACTUAL").font(.caption.bold()).tracking(2).foregroundStyle(area.accent)
                comparison("Calories (net)",log.netCalories,log.hasPlan ? goal.kcal:nil,"kcal")
                comparison("Protein",log.totals.protein,log.hasPlan ? goal.protein:nil,"g")
                comparison("Fat",log.totals.fat,log.hasPlan ? goal.fat:nil,"g")
                comparison("Carbohydrates",log.totals.carbs,log.hasPlan ? goal.carbs:nil,"g")
                Divider();comparison("Strength exercise",log.strengthCalories ?? 0,nil,"kcal");comparison("Cardio",log.cardio?.kcal ?? 0,nil,"kcal")
            }
            weekCard
            Text("Checked planned foods and additional foods count toward your total. Create your own daily plan; no personal diet is preloaded. Exercise calories are estimates, not a medical recommendation.").font(.caption).foregroundStyle(area.secondary)
        }.padding(16)}
        .sheet(item:$draft){FoodEditor(draft:$0)}
        .alert(finalMessage ?? "",isPresented:Binding(get:{finalMessage != nil},set:{if !$0{finalMessage=nil}})){Button("OK"){finalMessage=nil}}message:{Text("Net calories: "+number(store.journal.day(key).netCalories)+" kcal")}
        .confirmationDialog("Delete this entry?",isPresented:Binding(get:{deleting != nil},set:{if !$0{deleting=nil}})){Button("Delete",role:.destructive){if let d=deleting,let id=d.existing{store.day(key){l in if d.planned{l.deletePlanned(id)}else{l.foods.removeAll{$0.id==id};l.complete=false}}};deleting=nil}}
    }
    func foodLabel(_ f:Food)->some View{VStack(alignment:.leading,spacing:4){Text(f.title).font(.subheadline.weight(.medium));Text(f.portion).font(.caption).foregroundStyle(area.secondary);Text((f.estimated ? "≈ ":"")+number(f.totals.kcal)+" kcal").font(.caption.weight(.medium)).foregroundStyle(area.accent)}.frame(maxWidth:.infinity,alignment:.leading)}
    func addButton(_ meal:String,planned:Bool)->some View{Button{draft=FoodDraft(meal:meal,key:key,planned:planned)}label:{Label("Add",systemImage:"plus.circle").font(.subheadline).foregroundStyle(area.accent).frame(minHeight:40,alignment:.leading)}.buttonStyle(.plain).accessibilityLabel((planned ? "Plan ":"Log ")+meal)}
    func macro(_ name:String,_ value:Double)->some View{VStack(alignment:.leading,spacing:5){Text(name).foregroundStyle(area.accent).font(.caption.bold());Text(number(value)+" g").font(.caption)}.frame(maxWidth:.infinity,alignment:.leading)}
    func comparison(_ label:String,_ actual:Double,_ goal:Double?,_ units:String)->some View{VStack(alignment:.leading,spacing:4){HStack{Text(label);Spacer();Text(number(actual)+" "+units+(goal.map{" / "+number($0)+" "+units} ?? ""))};if let goal{let delta=actual-goal;Text(abs(delta)<0.05 ? "On target":(delta>0 ? "+":"−")+number(abs(delta))+" "+units+" vs plan").foregroundStyle(area.secondary).font(.caption)}}.font(.subheadline)}
    var weekCard:some View {let w=store.journal.week(date);return Card(area:area){Text("WEEKLY ENERGY").font(.caption.bold()).tracking(2).foregroundStyle(area.accent);Text(number(w.net)+" kcal").font(.system(size:30,weight:.light));Text("Eaten "+number(w.actual.kcal)+" · exercise "+number(w.spent)+" kcal").font(.caption).foregroundStyle(area.secondary);Text("Plan: "+number(w.target)+" kcal · finished "+String(w.completed)+"/"+String(w.planned)+" planned days").font(.subheadline).foregroundStyle(area.secondary);Text(w.verdict).font(.headline).foregroundStyle(area.accent)}}
}
struct FoodDraft:Identifiable {
    var id=UUID();var existing:UUID?;var key:String;var meal:String;var planned=false;var title="";var portion="";var kcal="";var protein="";var fat="";var carbs="";var estimated=false
    init(meal:String,key:String,planned:Bool=false){self.meal=meal;self.key=key;self.planned=planned}
    init(food:Food,key:String,planned:Bool=false){self.init(meal:food.meal,key:key,planned:planned);existing=food.id;title=food.title;portion=food.portion;kcal=number(food.totals.kcal);protein=number(food.totals.protein);fat=number(food.totals.fat);carbs=number(food.totals.carbs);estimated=food.estimated}
    func val(_ s:String)->Double?{Double(s.replacingOccurrences(of:",",with:".").filter{!$0.isWhitespace})}
    var totals:Nutrition?{guard let k=val(kcal),let p=val(protein),let f=val(fat),let c=val(carbs) else{return nil};let n=Nutrition(k,p,f,c);return n.valid ? n:nil}
}
struct FoodEditor:View {
    @Environment(FitStore.self) private var store;@Environment(ChatGPTConnection.self) private var ai;@Environment(\.dismiss) private var dismiss
    @State var draft:FoodDraft
    @State private var basis="";@State private var failure="";@State private var showAI=false
    @State private var selection:PhotosPickerItem?
    @State private var photo:Data?
    @State private var showCamera=false
    @State private var requestTask:Task<Void,Never>?
    @State private var loadingPhoto=false
    private let area=Area.food
    var body:some View{NavigationStack{
        ScrollView{VStack(alignment:.leading,spacing:16){
            Card(area:area){VStack(alignment:.leading,spacing:12){
                Text(draft.meal).font(.title3)
                TextField("Meal name, e.g. soup",text:$draft.title).textFieldStyle(.roundedBorder)
                TextField("Portion, e.g. 300 g",text:$draft.portion).textFieldStyle(.roundedBorder)
                HStack(spacing:10){
                    if UIImagePickerController.isSourceTypeAvailable(.camera){
                        Button{showCamera=true}label:{Label("Camera",systemImage:"camera.fill").frame(maxWidth:.infinity).padding(.vertical,12).background(area.surface,in:RoundedRectangle(cornerRadius:12))}
                    }
                    PhotosPicker(selection:$selection,matching:.images){Label("Meal photo",systemImage:"photo").frame(maxWidth:.infinity).padding(.vertical,12).background(area.surface,in:RoundedRectangle(cornerRadius:12))}
                }.font(.subheadline.weight(.medium)).foregroundStyle(area.accent).disabled(ai.busy || loadingPhoto)
                if let photo,let image=UIImage(data:photo){
                    Image(uiImage:image).resizable().scaledToFit().frame(maxHeight:200).frame(maxWidth:.infinity).clipShape(RoundedRectangle(cornerRadius:12))
                    Button("Remove photo"){self.photo=nil;selection=nil;requestTask?.cancel();requestTask=nil}.font(.caption).foregroundStyle(area.secondary)
                }
                Text("Photos are sent to ChatGPT only when you choose to estimate. Photos are not stored in the journal.").font(.caption).foregroundStyle(area.secondary)
            }}
            if ai.connected{
                PrimaryButton(title:ai.busy ? "Estimating…":(photo == nil ? "Estimate with ChatGPT":"Estimate from photo"),icon:"sparkles",area:area){estimate()}.disabled(ai.busy || loadingPhoto || (photo==nil && (draft.title.isEmpty || draft.portion.isEmpty)))
            }else{Button("Connect ChatGPT"){showAI=true}.foregroundStyle(area.accent)}
            Card(area:area){VStack(alignment:.leading,spacing:10){
                Text("Nutrition for the whole portion").font(.headline)
                field("Calories, kcal",$draft.kcal);field("Protein, g",$draft.protein);field("Fat, g",$draft.fat);field("Carbs, g",$draft.carbs)
                Toggle("Approximate estimate",isOn:$draft.estimated)
                if !basis.isEmpty{Text(basis).font(.footnote).foregroundStyle(area.secondary)}
                if !failure.isEmpty{Text(failure).foregroundStyle(.red).font(.footnote)}
            }}
            PrimaryButton(title:"Save",icon:"checkmark",area:area){guard let totals=draft.totals else{return};var f=Food(title:draft.title,portion:draft.portion,meal:draft.meal,totals:totals,estimated:draft.estimated);if let id=draft.existing{f.id=id};store.day(draft.key){l in if draft.planned{l.savePlanned(f)}else{l.foods.removeAll{$0.id==f.id};l.foods.append(f);l.complete=false}};if store.error==nil{dismiss()}}.disabled(ai.busy || draft.totals==nil || draft.title.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty || draft.portion.isEmpty)
            Text("A photo cannot reveal exact weight or ingredients. Review the estimate before saving.").font(.caption).foregroundStyle(area.secondary)
        }.padding(16)}
        .background(area.background).navigationTitle(draft.planned ? "Plan meal":"Log meal").navigationBarTitleDisplayMode(.inline)
        .toolbar{ToolbarItem(placement:.cancellationAction){Button("Cancel"){requestTask?.cancel();dismiss()}}}
        .toolbar{ToolbarItemGroup(placement:.keyboard){Spacer();Button("Done"){UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),to:nil,from:nil,for:nil)}}}
        .sheet(isPresented:$showAI){SettingsScreen()}
        .fullScreenCover(isPresented:$showCamera){FoodCamera{image in
            showCamera=false
            if let image{accept(image)}
        }.ignoresSafeArea()}
        .onChange(of:selection){_,item in
            guard let item else{return}
            loadingPhoto=true
            Task{defer{loadingPhoto=false}
                guard let bytes=try? await item.loadTransferable(type:Data.self),let ui=UIImage(data:bytes),selection==item else {failure="Could not open the selected photo.";return}
                accept(ui)
            }
        }
    }}
    func accept(_ image:UIImage) {
        guard let data=foodJPEG(image) else{failure="Could not prepare the photo.";return}
        photo=data
        draft.kcal="";draft.protein="";draft.fat="";draft.carbs="";basis=""
        failure="Photo ready. Choose Estimate with ChatGPT to send it, or enter values manually."
    }
    func estimate(){
        guard !ai.busy else{return}
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),to:nil,from:nil,for:nil)
        let title=draft.title, portion=draft.portion, jpeg=photo
        let phrase="Meal: "+(title.isEmpty ? "identify from photo":title)+"; portion: "+(portion.isEmpty ? "estimate from photo":portion)
        requestTask?.cancel();failure=""
        requestTask=Task{
            do{
                let e=try await ai.estimate(phrase,jpeg:jpeg)
                guard !Task.isCancelled,photo==jpeg,draft.title==title,draft.portion==portion else{return}
                if title.isEmpty{draft.title=e.title ?? ""}
                if portion.isEmpty{draft.portion=e.portion ?? ""}
                draft.kcal=number(e.kcal);draft.protein=number(e.protein);draft.fat=number(e.fat);draft.carbs=number(e.carbs);draft.estimated=true;basis=e.basis
            }catch{if !Task.isCancelled{failure="No estimate received. Clarify the meal or enter values manually."}}
        }
    }
    func field(_ label:String,_ binding:Binding<String>)->some View{HStack{Text(label).font(.subheadline);Spacer();TextField("0",text:binding).keyboardType(.decimalPad).multilineTextAlignment(.trailing).textFieldStyle(.roundedBorder).frame(width:100)}}
}
func foodJPEG(_ image:UIImage)->Data? {
    guard image.size.width>0,image.size.height>0 else{return nil}
    let scale=min(1,1280/max(image.size.width,image.size.height))
    let size=CGSize(width:max(1,image.size.width*scale),height:max(1,image.size.height*scale))
    let format=UIGraphicsImageRendererFormat();format.scale=1;format.opaque=true
    let renderer=UIGraphicsImageRenderer(size:size,format:format)
    let rendered=renderer.image{context in UIColor.white.setFill();context.fill(CGRect(origin:.zero,size:size));image.draw(in:CGRect(origin:.zero,size:size))}
    for quality in [0.82,0.65,0.45]{ if let data=rendered.jpegData(compressionQuality:quality),data.count<=1_500_000{return data}}
    return nil
}
struct FoodCamera:UIViewControllerRepresentable {
    let finish:(UIImage?)->Void
    func makeCoordinator()->Coordinator{Coordinator(finish)}
    func makeUIViewController(context:Context)->UIImagePickerController{
        let picker=UIImagePickerController();picker.sourceType = .camera;picker.cameraCaptureMode = .photo;picker.delegate=context.coordinator;return picker
    }
    func updateUIViewController(_ controller:UIImagePickerController,context:Context){}
    final class Coordinator:NSObject,UIImagePickerControllerDelegate,UINavigationControllerDelegate{
        let finish:(UIImage?)->Void
        init(_ finish:@escaping(UIImage?)->Void){self.finish=finish}
        func imagePickerControllerDidCancel(_ picker:UIImagePickerController){finish(nil)}
        func imagePickerController(_ picker:UIImagePickerController,didFinishPickingMediaWithInfo info:[UIImagePickerController.InfoKey:Any]){finish(info[.originalImage] as? UIImage)}
    }
}
struct TrainingDateTile:View {
    let weekday:String,dayNumber:String,labels:String
    let count:Int
    let completed:Bool
    let foreground:Color,background:Color,border:Color
    let targeted:Bool
    var body:some View {
        VStack(alignment:.leading,spacing:4){
            HStack{
                Text(weekday).font(.caption.weight(.medium))
                Spacer()
                Text(dayNumber).font(.title3.weight(.semibold))
            }
            Spacer(minLength:2)
            if !labels.isEmpty{Text(labels).font(.system(size:10,weight:.medium)).lineLimit(2)}
            HStack(spacing:3){
                Image(systemName:completed ? "checkmark.circle.fill":"dumbbell").font(.caption2)
                Text(count==0 ? "＋":String(count)+" ex.").font(.caption2.weight(.medium))
            }
        }
        .padding(9)
        .frame(maxWidth:.infinity,minHeight:80,maxHeight:80,alignment:.leading)
        .foregroundStyle(foreground)
        .background(background,in:RoundedRectangle(cornerRadius:12))
        .overlay(RoundedRectangle(cornerRadius:12).strokeBorder(border,lineWidth:targeted ? 3:1))
        .contentShape(RoundedRectangle(cornerRadius:12))
    }
}
struct WorkoutScreen:View {
    @Environment(FitStore.self) private var store
    @Binding var date:Date
    let area=Area.workout
    @State private var building=true
    @State private var editor:WorkoutDraft?
    @State private var target:String?
    @State private var cardioEditor=false
    @State private var strengthEditor=false
    @State private var clearingKey:String?
    var key:String{CalendarDay.key(date)}
    var plan:TrainingPlan{store.journal.trainingPlan(key)}
    var body:some View {
        VStack(spacing:8) {
            calendar.padding(.horizontal,16)
            if building {builder} else {orderedWorkout}
        }
        .onAppear{building=store.journal.trainingPlan(key).exercises.isEmpty}
        .sheet(item:$editor){WorkoutEditor(draft:$0)}
        .sheet(isPresented:$cardioEditor){CardioEditor(key:key,existing:store.journal.day(key).cardio)}
        .sheet(isPresented:$strengthEditor){StrengthEnergyEditor(key:key,existing:store.journal.day(key).strengthCalories)}
        .confirmationDialog("Clear this workout plan?",isPresented:Binding(get:{clearingKey != nil},set:{if !$0{clearingKey=nil}}),titleVisibility:.visible){
            Button("Clear day plan",role:.destructive){
                if let dayKey=clearingKey{store.update{$0.clearTrainingPlan(dayKey)};if key==dayKey{building=false}}
                clearingKey=nil
            }
            Button("Cancel",role:.cancel){clearingKey=nil}
        }message:{Text("Only the selected day’s exercise plan is removed. Logged results and energy remain.")}

    }
    var calendar:some View {
        VStack(spacing:8) {
            HStack {
                Button{changeDay(-1)}label:{Image(systemName:"chevron.left").frame(width:44,height:38)}
                Spacer()
                DatePicker("Date",selection:Binding(get:{date},set:{date=$0;building=false}),displayedComponents:.date).labelsHidden().environment(\.locale,Locale(identifier:"en_US"))
                Spacer()
                Button{changeDay(1)}label:{Image(systemName:"chevron.right").frame(width:44,height:38)}
            }
            LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:8),count:4),spacing:8) {
                ForEach(CalendarDay.week(date),id:\.self){dayKey in
                    if let dayDate=CalendarDay.date(dayKey){dayTile(dayKey,dayDate)}
                }
            }
        }
        .padding(.bottom,5)
    }
    func dayTile(_ dayKey:String,_ dayDate:Date)->some View {
        let p=store.journal.trainingPlan(dayKey)
        let log=store.journal.day(dayKey)
        let selected=key==dayKey
        let weekdays=dayDate.formatted(.dateTime.weekday(.abbreviated).locale(Locale(identifier:"en_US")))
        let dayNumber=dayDate.formatted(.dateTime.day())
        let labels=p.groups.map(shortGroup).joined(separator:" · ")
        let border:Color = target==dayKey ? .white:area.accent.opacity(!p.exercises.isEmpty ? 0.6:0.12)
        return Button{date=dayDate;building=false}label:{
            TrainingDateTile(weekday:weekdays,dayNumber:dayNumber,labels:labels,count:p.exercises.count,completed:!log.workouts.isEmpty || log.cardio != nil,foreground:selected ? Color.black:area.secondary,background:selected ? area.accent:area.surface,border:border,targeted:target==dayKey)
        }
        .buttonStyle(.plain)
        .dropDestination(for:String.self){items,_ in
            var candidate=store.journal
            var accepted=false
            for item in items {if candidate.addTrainingItem(item,to:dayKey){accepted=true}}
            guard accepted else{return false}
            store.update{$0=candidate}
            date=dayDate;building=true;target=nil
            return store.error==nil
        }isTargeted:{over in if over{target=dayKey}else if target==dayKey{target=nil}}
        .accessibilityLabel(weekdays+" "+dayNumber+", exercises: "+String(p.exercises.count))
        .accessibilityHint("Drag a muscle group or exercise here")
    }
    func shortGroup(_ group:String)->String {
        switch group{case "Core":"Core";default:group}
    }
    func groupIcon(_ group:String)->String {
        switch group{
        case "Back":"figure.strengthtraining.traditional"
        case "Chest":"dumbbell.fill"
        case "Shoulders":"figure.arms.open"
        case "Arms":"figure.strengthtraining.functional"
        case "Legs":"figure.walk"
        case "Cardio":"figure.run"
        default:"figure.core.training"
        }
    }
    func changeDay(_ delta:Int){
        if let d=CalendarDay.calendar.date(byAdding:.day,value:delta,to:date){date=d;building=false}
    }
    func add(_ token:String){
        var candidate=store.journal
        guard candidate.addTrainingItem(token,to:key) else{return}
        store.update{$0=candidate}
    }
    var builder:some View{
        ScrollView{
            VStack(alignment:.leading,spacing:12){
                HStack{Text("WORKOUT BUILDER").font(.caption.bold()).tracking(2).foregroundStyle(area.accent);Spacer();Button("Done"){building=false}.font(.subheadline.bold()).foregroundStyle(area.accent)}
                if !plan.exercises.isEmpty || !plan.groups.isEmpty{clearPlanButton}
                Text("Drag a group or exercise onto a day. Tap + to add or the checkmark to remove.").font(.caption).foregroundStyle(area.secondary)
                LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:9){
                    ForEach(Seed.groups,id:\.self){g in
                        let assigned=plan.groups.contains(g)
                        Button{
                            if assigned && !plan.exercises.contains(where:{id in Seed.exercises.first(where:{$0.id==id})?.group==g}){store.update{$0.removeGroup(key,group:g)}}
                            else{add("fitfood.group:"+g)}
                        }label:{
                            HStack(spacing:7){Image(systemName:groupIcon(g));Text(g).font(.subheadline.weight(.medium)).lineLimit(2);Spacer(minLength:0);if assigned{Image(systemName:"checkmark.circle.fill")}}
                                .frame(maxWidth:.infinity,minHeight:52).padding(.horizontal,11)
                                .background(assigned ? area.accent:area.surface,in:RoundedRectangle(cornerRadius:14))
                                .foregroundStyle(assigned ? .black:.white)
                        }.buttonStyle(.plain).draggable("fitfood.group:"+g)
                            .accessibilityHint("Press and drag to a day or tap")
                    }
                }
                if plan.groups.isEmpty{Text("Choose muscle groups for this date.").foregroundStyle(area.secondary).font(.subheadline)}
                ForEach(plan.groups,id:\.self){group in
                    Text(group).font(.title3.weight(.light)).foregroundStyle(area.accent)
                    ForEach(Seed.exercises.filter{$0.group==group}){ex in
                        let added=plan.exercises.contains(ex.id)
                        let actual=store.journal.day(key).workouts.contains(where:{$0.exerciseID==ex.id}) || (ex.id=="cardio" && store.journal.day(key).cardio != nil)
                        Button{
                            if added && !actual{store.update{$0.removeTraining(key,id:ex.id)}}
                            else if !added{add("fitfood.exercise:"+ex.id)}
                        }label:{
                            HStack(spacing:11){
                                Image(systemName:"dumbbell").foregroundStyle(area.accent)
                                Text(ex.title).font(.subheadline.weight(.medium)).frame(maxWidth:.infinity,alignment:.leading)
                                Image(systemName:actual ? "lock.circle.fill":(added ? "checkmark.circle.fill":"plus.circle")).font(.title2).foregroundStyle(area.accent)
                            }.padding(13).background(area.surface,in:RoundedRectangle(cornerRadius:12))
                        }.buttonStyle(.plain).draggable("fitfood.exercise:"+ex.id)
                           .accessibilityHint(actual ? "Logged results stay saved":(added ? "Tap to remove from plan":"Tap or drag to add"))
                    }
                }
                if !plan.exercises.isEmpty{PrimaryButton(title:"Open workout · \(plan.exercises.count)",icon:"list.bullet",area:area){building=false}}
            }.padding(16)
        }
    }
    var clearPlanButton:some View {
        Button{
            clearingKey=key
        }label:{
            Label("Clear day plan",systemImage:"trash").font(.subheadline.weight(.medium))
                .frame(maxWidth:.infinity,alignment:.leading).padding(.vertical,8)
                .foregroundStyle(Color(hex:0xE9A397))
        }.buttonStyle(.plain)
    }
    var orderedWorkout:some View{
        VStack(spacing:8){
            HStack{
                VStack(alignment:.leading,spacing:3){Text("WORKOUT").font(.caption.bold()).tracking(2).foregroundStyle(area.accent);Text("Exercises: \(plan.exercises.count)").font(.caption).foregroundStyle(area.secondary)}
                Spacer()
                Button{building=true}label:{Label("Build",systemImage:"plus.square.on.square").font(.subheadline.weight(.semibold)).foregroundStyle(area.accent)}
            }.padding(.horizontal,16)
            if !plan.exercises.isEmpty || !plan.groups.isEmpty{clearPlanButton.padding(.horizontal,16)}
            if plan.exercises.isEmpty {
                Spacer()
                Text("No workout planned for this date.").font(.subheadline).foregroundStyle(area.secondary).multilineTextAlignment(.center).padding()
                PrimaryButton(title:"Build workout",icon:"plus.circle",area:area){building=true}.padding(.horizontal,16)
                Spacer()
            }else{
                Text("Drag the handle to reorder. Tap + to log results.").font(.caption).foregroundStyle(area.secondary).frame(maxWidth:.infinity,alignment:.leading).padding(.horizontal,16)
                List{
                    ForEach(plan.exercises,id:\.self){id in
                        if let ex=Seed.exercises.first(where:{$0.id==id}){orderedRow(ex)}
                    }.onMove{source,destination in
                        var ids=plan.exercises;ids.move(fromOffsets:source,toOffset:destination)
                        store.update{j in for (i,id) in ids.enumerated(){if let from=j.trainingPlan(key).exercises.firstIndex(of:id){j.moveTraining(key,from:from,to:i)}}}
                    }
                    .listRowBackground(area.surface)
                    .listRowSeparatorTint(area.accent.opacity(0.13))
                }.listStyle(.plain).scrollContentBackground(.hidden).environment(\.editMode,.constant(.active))
                if plan.exercises.contains(where:{$0 != "cardio"}) || store.journal.day(key).strengthCalories != nil {
                    Button{strengthEditor=true}label:{
                        HStack{
                            VStack(alignment:.leading,spacing:4){Text("Strength · energy spent").font(.subheadline.weight(.semibold));Text("Strength only, from your tracker").font(.caption2).foregroundStyle(area.secondary)}
                            Spacer()
                            Text(store.journal.day(key).strengthCalories.map{number($0)+" kcal"} ?? "Log").foregroundStyle(area.accent)
                            Image(systemName:"pencil.circle").foregroundStyle(area.accent)
                        }.padding(13).background(area.surface,in:RoundedRectangle(cornerRadius:13))
                    }.buttonStyle(.plain).padding(.horizontal,16).padding(.bottom,5)
                }

            }
        }
    }
    @ViewBuilder func orderedRow(_ ex:Exercise)->some View{
        if ex.id=="cardio"{cardioRow}else{
        let log=store.journal.day(key)
        let actual=log.workouts.first{$0.exerciseID==ex.id}
        let history=store.journal.history(ex.id,before:key)
        let previous=history.keys.sorted().last.flatMap{history[$0]?.sets} ?? ex.reference
        HStack(spacing:10){
            VStack(alignment:.leading,spacing:5){
                Text(ex.title).font(.subheadline.weight(.semibold))
                if !ex.note.isEmpty{Text(ex.note).font(.caption2).foregroundStyle(area.secondary)}
                if actual != nil{Text("Logged").font(.caption).foregroundStyle(.green)}
                Text(setSummary(actual?.sets ?? previous)).font(.caption).foregroundStyle(area.secondary).lineLimit(2)
            }.frame(maxWidth:.infinity,alignment:.leading)
            Button{editor=WorkoutDraft(key:key,exercise:ex,actual:actual,previous:previous)}label:{Image(systemName:actual == nil ? "plus.circle":"pencil.circle").font(.title2).foregroundStyle(area.accent).frame(width:44,height:44)}.buttonStyle(.borderless).accessibilityLabel("Log results: "+ex.title)
        }.padding(.vertical,7)
        .contextMenu{
            if actual==nil {Button("Remove from plan",role:.destructive){store.update{$0.removeTraining(key,id:ex.id)}}}
            if let i=plan.exercises.firstIndex(of:ex.id){
                if i>0{Button("Move up"){store.update{$0.moveTraining(key,from:i,to:i-1)}}}
                if i+1<plan.exercises.count{Button("Move down"){store.update{$0.moveTraining(key,from:i,to:i+1)}}}
            }
        }
        }
    }
    var cardioRow:some View{
        let c=store.journal.day(key).cardio
        return HStack{
            VStack(alignment:.leading,spacing:5){
                Text("Cardio").font(.headline)
                if let c{Text(number(c.speed)+" km/h · "+number(c.incline)+"% · "+String(c.pulse)+" bpm").font(.caption).foregroundStyle(area.secondary);Text(number(c.minutes)+" min · −"+number(c.kcal)+" kcal").font(.caption).foregroundStyle(area.accent)}
                else{Text("Speed, incline, heart rate, time, calories").font(.caption).foregroundStyle(area.secondary)}
            }.frame(maxWidth:.infinity,alignment:.leading)
            Button{cardioEditor=true}label:{Image(systemName:c==nil ? "plus.circle":"pencil.circle").font(.title2).foregroundStyle(area.accent).frame(width:44,height:44)}.buttonStyle(.borderless)
        }.contextMenu{
            if c==nil{Button("Remove from plan",role:.destructive){store.update{$0.removeTraining(key,id:"cardio")}}}
            if let i=plan.exercises.firstIndex(of:"cardio"){
                if i>0{Button("Move up"){store.update{$0.moveTraining(key,from:i,to:i-1)}}}
                if i+1<plan.exercises.count{Button("Move down"){store.update{$0.moveTraining(key,from:i,to:i+1)}}}
            }
        }
    }
}
func setSummary(_ sets:[LiftSet])->String { sets.isEmpty ? "No previous results":sets.map{s in (s.kg.map{number($0)+" kg"} ?? "body weight")+(s.reps.map{" × "+String($0)} ?? " · no reps")}.joined(separator:" · ") }
struct SetRow:Identifiable {var id=UUID();var kg="";var reps=""}
struct WorkoutDraft:Identifiable {
    var id=UUID();var key:String;var exercise:Exercise;var actual:Workout?;var previous:[LiftSet];var rows:[SetRow]
    init(key:String,exercise:Exercise,actual:Workout?,previous:[LiftSet]){self.key=key;self.exercise=exercise;self.actual=actual;self.previous=previous;rows=(actual?.sets ?? (previous.isEmpty ? Array(repeating:LiftSet(nil,nil),count:4):previous)).map{SetRow(kg:$0.kg.map(number) ?? "",reps:actual != nil ? ($0.reps.map(String.init) ?? ""):"")}}
}
struct WorkoutEditor:View {
    @Environment(FitStore.self) private var store;@Environment(\.dismiss) private var dismiss;@State var draft:WorkoutDraft;@State private var deleting=false
    private let area=Area.workout
    var parsed:[LiftSet]?{
        var output:[LiftSet]=[]
        for row in draft.rows {
            if row.reps.trimmingCharacters(in:.whitespaces).isEmpty {if draft.actual != nil {return nil};continue}
            guard let reps=Int(row.reps) else{return nil}
            let kg=Double(row.kg.replacingOccurrences(of:",",with:"."))
            if !row.kg.isEmpty && kg==nil{return nil}
            let set=LiftSet(kg,reps);guard set.valid else{return nil};output.append(set)
        };return output.isEmpty ? nil:output
    }
    var body:some View{NavigationStack{ScrollView{VStack(alignment:.leading,spacing:16){
        Text(draft.exercise.title).font(.title.weight(.light))
        Card(area:area){Text("PREVIOUS RESULTS").font(.caption.bold()).tracking(2).foregroundStyle(area.accent);Text(setSummary(draft.previous)).font(.subheadline);Text(draft.exercise.note).font(.caption).foregroundStyle(area.secondary)}
        HStack{Text("Set");Spacer();Text("Weight, kg").frame(width:100);Text("Reps").frame(width:100)}.font(.caption).foregroundStyle(area.secondary)
        ForEach(Array(draft.rows.enumerated()),id:\.element.id){i,_ in HStack{Text(String(i+1)).font(.title3);Spacer();TextField("—",text:$draft.rows[i].kg).keyboardType(.decimalPad).textFieldStyle(.roundedBorder).frame(width:100);TextField("—",text:$draft.rows[i].reps).keyboardType(.numberPad).textFieldStyle(.roundedBorder).frame(width:100)}}
        Button("+ Set"){draft.rows.append(SetRow(kg:draft.rows.last?.kg ?? ""))}.foregroundStyle(area.accent).disabled(draft.rows.count>=30)
        if draft.rows.count>1{Button("Remove last set"){draft.rows.removeLast()}.foregroundStyle(area.secondary)}
        PrimaryButton(title:"Save workout",icon:"checkmark",area:area){guard let sets=parsed else{return};var w=Workout(exerciseID:draft.exercise.id,sets:sets);if let old=draft.actual{w.id=old.id};store.day(draft.key){l in l.workouts.removeAll{$0.exerciseID==w.exerciseID};l.workouts.append(w)};if store.error==nil{dismiss()}}.disabled(parsed==nil)
        if draft.actual != nil{Button("Delete workout result",role:.destructive){deleting=true}}
        Text("Leave weight empty for body-weight exercises. Only sets with recorded reps are saved.").font(.caption).foregroundStyle(area.secondary)
    }.padding(16)}.background(area.background).navigationTitle("Exercise").navigationBarTitleDisplayMode(.inline).toolbar{ToolbarItem(placement:.cancellationAction){Button("Cancel"){dismiss()}}}.toolbar{ToolbarItemGroup(placement:.keyboard){Spacer();Button("Done"){UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),to:nil,from:nil,for:nil)}}}.confirmationDialog("Delete this day’s workout result?",isPresented:$deleting){Button("Delete",role:.destructive){store.day(draft.key){$0.workouts.removeAll{$0.exerciseID==draft.exercise.id}};if store.error==nil{dismiss()}}}}}
}
struct CardioEditor:View {
    @Environment(FitStore.self) private var store;@Environment(\.dismiss) private var dismiss
    var key:String;var existing:CardioLog?
    @State private var speed=""
    @State private var incline=""
    @State private var pulse=""
    @State private var minutes=""
    @State private var energy=""
    @State private var deleting=false
    let area=Area.workout
    init(key:String,existing:CardioLog?){self.key=key;self.existing=existing
        _speed=State(initialValue:existing.map{number($0.speed)} ?? "")
        _incline=State(initialValue:existing.map{number($0.incline)} ?? "")
        _pulse=State(initialValue:existing.map{String($0.pulse)} ?? "")
        _minutes=State(initialValue:existing.map{number($0.minutes)} ?? "")
        _energy=State(initialValue:existing.map{number($0.kcal)} ?? "")
    }
    var record:CardioLog?{
        guard let s=decimal(speed),let i=decimal(incline),let p=Int(pulse),let m=decimal(minutes),let e=decimal(energy) else{return nil}
        let c=CardioLog(speed:s,incline:i,pulse:p,minutes:m,kcal:e);return c.valid ? c:nil
    }
    var body:some View{NavigationStack{
        ScrollView{VStack(alignment:.leading,spacing:16){
            Card(area:area){HStack(alignment:.top,spacing:14){
                VStack(alignment:.leading,spacing:11){
                    Text("DETAILS").font(.caption.bold()).foregroundStyle(area.accent)
                    input("Speed · km/h",$speed)
                    input("Incline · %",$incline)
                    input("Heart rate · bpm",$pulse)
                }.frame(maxWidth:.infinity,alignment:.leading)
                Divider()
                VStack(alignment:.leading,spacing:11){
                    Text("TIME").font(.caption.bold()).foregroundStyle(area.accent)
                    input("Minutes",$minutes)
                }.frame(maxWidth:.infinity,alignment:.leading)
            }}
            Card(area:area){VStack(alignment:.leading,spacing:10){input("Energy spent · kcal",$energy);Text("Cardio only, excluding strength.").font(.caption).foregroundStyle(area.secondary)}}
            PrimaryButton(title:"Save cardio",icon:"checkmark",area:area){if let c=record{store.day(key){_ = $0.setCardio(c)};if store.error==nil{dismiss()}}}.disabled(record==nil)
            if existing != nil{Button("Delete cardio result",role:.destructive){deleting=true}}
        }.padding(16)}.background(area.background)
        .navigationTitle("Cardio").navigationBarTitleDisplayMode(.inline).toolbar{ToolbarItem(placement:.cancellationAction){Button("Cancel"){dismiss()}}}.toolbar{ToolbarItemGroup(placement:.keyboard){Spacer();Button("Done"){UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),to:nil,from:nil,for:nil)}}}
        .confirmationDialog("Delete only the logged cardio?",isPresented:$deleting){Button("Delete",role:.destructive){store.day(key){_ = $0.setCardio(nil)};if store.error==nil{dismiss()}}}
    }}
    func input(_ label:String,_ value:Binding<String>)->some View{VStack(alignment:.leading,spacing:4){Text(label).font(.caption);TextField("—",text:value).keyboardType(.decimalPad).textFieldStyle(.roundedBorder)}}
}
func decimal(_ s:String)->Double?{Double(s.replacingOccurrences(of:",",with:".").filter{!$0.isWhitespace})}
struct StrengthEnergyEditor:View {
    @Environment(FitStore.self) private var store;@Environment(\.dismiss) private var dismiss
    var key:String
    @State private var value:String
    init(key:String,existing:Double?){self.key=key;_value=State(initialValue:existing.map(number) ?? "")}
    var valid:Bool{value.isEmpty || (decimal(value).map{$0.isFinite && (0...10000).contains($0)} ?? false)}
    var body:some View{NavigationStack{VStack(alignment:.leading,spacing:20){
        Text("Strength training energy").font(.title2)
        TextField("Calories from your tracker",text:$value).keyboardType(.decimalPad).textFieldStyle(.roundedBorder)
        Text("Log strength calories only. If your tracker already includes cardio, avoid double counting.").font(.footnote).foregroundStyle(.secondary)
        PrimaryButton(title:"Save",icon:"checkmark",area:.workout){store.day(key){_ = $0.setStrengthCalories(decimal(value))};if store.error==nil{dismiss()}}.disabled(!valid)
        Spacer()
    }.padding(20).background(Area.workout.background).navigationTitle("Energy expenditure").toolbar{ToolbarItem(placement:.cancellationAction){Button("Cancel"){dismiss()}}}}}
}
struct SettingsScreen:View {
    @Environment(ChatGPTConnection.self) private var ai;@Environment(FitStore.self) private var store;@Environment(\.dismiss) private var dismiss
    var body:some View{NavigationStack{Form{Section("ChatGPT"){Text(ai.status);if !ai.connected{Button("Sign in with ChatGPT"){Task{await ai.signIn()}}.disabled(ai.busy)};if ai.hasSaved{Button("Check ChatGPT connection"){Task{await ai.verifyConnection()}}.disabled(ai.busy);Button("Disconnect",role:.destructive){ai.disconnect()}.disabled(ai.busy)};Text("Optional connection. No API key is requested. Only the chosen meal and photo are sent when you request an estimate.").font(.caption)}
        Section("Calorie target evaluation"){Stepper("Tolerance ±\(Int(store.journal.tolerance))%",value:Binding(get:{store.journal.tolerance},set:{n in store.update{$0.tolerance=n}}),in:1...20,step:1);Text("The day and week are evaluated once the planned days are finished.").font(.caption)}
        Section("Data"){Text("The journal is stored locally on the iPhone. Deleting the app deletes its records.").font(.footnote)}
    }.navigationTitle("Settings").toolbar{ToolbarItem(placement:.cancellationAction){Button("Close"){dismiss()}}}}}
}
