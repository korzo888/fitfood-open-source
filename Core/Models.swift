import Foundation
public enum FitError: Error { case invalid }
public struct Nutrition: Codable, Equatable, Sendable {
    public var kcal, protein, fat, carbs: Double
    public init(_ kcal: Double=0,_ protein: Double=0,_ fat: Double=0,_ carbs: Double=0) { self.kcal=kcal; self.protein=protein; self.fat=fat; self.carbs=carbs }
    public static let zero=Nutrition()
    public static func +(a:Self,b:Self)->Self { .init(a.kcal+b.kcal,a.protein+b.protein,a.fat+b.fat,a.carbs+b.carbs) }
    public var valid: Bool { [kcal,protein,fat,carbs].allSatisfy{ $0.isFinite && $0 >= 0 && $0 <= 20000 } && kcal > 0 }
}
public struct Meal: Codable, Identifiable, Sendable { public var id:String; public var title:String; public var items:[String]; public var kcal:Double }
public struct Food: Codable, Identifiable, Equatable, Sendable {
    public var id=UUID(); public var title:String; public var portion:String; public var meal:String; public var totals:Nutrition; public var estimated:Bool
    public init(title:String,portion:String,meal:String,totals:Nutrition,estimated:Bool=false) { self.title=title;self.portion=portion;self.meal=meal;self.totals=totals;self.estimated=estimated }
}
public struct Estimate: Codable, Sendable {
    public var kcal, protein, fat, carbs:Double; public var basis:String
    public var title:String?;public var portion:String?
    public var totals:Nutrition { .init(kcal,protein,fat,carbs) }
    public static func parse(_ s:String)throws->Self {
        let v=try JSONDecoder().decode(Self.self,from:Data(s.trimmingCharacters(in:.whitespacesAndNewlines).utf8))
        guard v.totals.valid,!v.basis.isEmpty,v.basis.count<=500,(v.title?.count ?? 0)<=150,(v.portion?.count ?? 0)<=150 else {throw FitError.invalid};return v
    }
}
public struct LiftSet: Codable, Equatable, Identifiable, Sendable {
    public var id=UUID(); public var kg:Double?; public var reps:Int?
    public init(_ kg:Double?,_ reps:Int?) {self.kg=kg;self.reps=reps}
    public var valid:Bool { guard let r=reps,r>0,r<=1000 else{return false};return kg.map{$0.isFinite && $0>=0 && $0<=2000} ?? true }
}
public struct Exercise: Codable, Identifiable, Sendable {
    public var id:String; public var group:String; public var title:String; public var note:String; public var reference:[LiftSet]
}
public struct Workout: Codable, Identifiable, Sendable {
    public var id=UUID(); public var exerciseID:String;public var sets:[LiftSet]
    public init(exerciseID:String,sets:[LiftSet]){self.exerciseID=exerciseID;self.sets=sets}
}
public struct PlannedFood: Identifiable, Sendable {
    public let id:String
    public let title:String
    public let totals:Nutrition
}
public struct CardioLog: Codable, Equatable, Sendable {
    public var speed:Double
    public var incline:Double
    public var pulse:Int
    public var minutes:Double
    public var kcal:Double
    public init(speed:Double,incline:Double,pulse:Int,minutes:Double,kcal:Double){self.speed=speed;self.incline=incline;self.pulse=pulse;self.minutes=minutes;self.kcal=kcal}
    public var valid:Bool {speed.isFinite && (0...60).contains(speed) && incline.isFinite && (-30...50).contains(incline) && (1...250).contains(pulse) && minutes.isFinite && minutes>0 && minutes<=1440 && kcal.isFinite && (0...10000).contains(kcal)}
}
public struct DayLog: Codable, Sendable {
    public var foods:[Food]=[];public var workouts:[Workout]=[];public var complete=false
    public var checkedPlanItems:Set<String>?
    public var plannedFoods:[Food]?
    public var cardio:CardioLog?
    public var strengthCalories:Double?
    public init(){}
    public var manualTotals:Nutrition {foods.reduce(.zero){$0+$1.totals}}
    public var confirmedPlanTotals:Nutrition {
        let ids=checkedPlanItems ?? []
        return (plannedFoods ?? []).filter{ids.contains($0.id.uuidString)}.reduce(.zero){$0+$1.totals}
    }
    public var totals:Nutrition {manualTotals+confirmedPlanTotals}
    public var target:Nutrition {(plannedFoods ?? []).reduce(.zero){$0+$1.totals}}
    public var hasPlan:Bool {!(plannedFoods ?? []).isEmpty}
    public var spentCalories:Double {(strengthCalories ?? 0)+(cardio?.kcal ?? 0)}
    public var netCalories:Double {totals.kcal-spentCalories}
    public mutating func setStrengthCalories(_ value:Double?)->Bool {
        if let value,(!value.isFinite || !(0...10000).contains(value)){return false}
        strengthCalories=value;complete=false;return true
    }
    public mutating func setCardio(_ value:CardioLog?)->Bool {
        if let value,!value.valid{return false}
        cardio=value;complete=false;return true
    }
    public var hasFood:Bool {!foods.isEmpty || !(checkedPlanItems ?? []).isEmpty}
    public mutating func savePlanned(_ food:Food){var items=plannedFoods ?? [];items.removeAll{$0.id==food.id};items.append(food);plannedFoods=items;complete=false}
    public mutating func deletePlanned(_ id:UUID){plannedFoods?.removeAll{$0.id==id};checkedPlanItems?.remove(id.uuidString);complete=false}
    public func checked(_ id:String)->Bool {checkedPlanItems?.contains(id) ?? false}
    @discardableResult public mutating func togglePlanItem(_ id:String)->Bool{
        guard (plannedFoods ?? []).contains(where:{$0.id.uuidString==id}) else{return false}
        var items=checkedPlanItems ?? []
        if items.contains(id){items.remove(id)}else{items.insert(id)}
        checkedPlanItems=items;complete=false;return true
    }
}
public enum CalendarDay {
    public static var calendar:Calendar {var c=Calendar(identifier:.gregorian);c.firstWeekday=2;c.locale=Locale(identifier:"en_US");c.timeZone = .current;return c}
    public static func key(_ d:Date)->String {let p=calendar.dateComponents([.year,.month,.day],from:d);return String(format:"%04d-%02d-%02d",p.year!,p.month!,p.day!)}
    public static func date(_ key:String)->Date? {let f=DateFormatter();f.calendar=calendar;f.locale=Locale(identifier:"en_US_POSIX");f.timeZone=calendar.timeZone;f.dateFormat="yyyy-MM-dd";f.isLenient=false;return f.date(from:key)}
    public static func week(_ d:Date)->[String] {let c=calendar;guard let start=c.dateInterval(of:.weekOfYear,for:d)?.start else{return []};return (0..<7).compactMap{c.date(byAdding:.day,value:$0,to:start)}.map(key)}
}
public enum Seed {
    // Generic catalog only. No pre-filled personal meals, targets, weights or reps.
    public static let mealNames=["Breakfast","Lunch","Snack","Dinner","Evening snack","Before bed"]
    public static let groups=["Back","Chest","Shoulders","Arms","Legs","Core","Cardio"]
    private static func e(_ id:String,_ group:String,_ title:String,_ note:String="")->Exercise {
        .init(id:id,group:group,title:title,note:note,reference:[])
    }
    public static let exercises:[Exercise]=[
      e("abs","Core","Seated machine crunch"), e("hyper","Core","Back extension"),
      e("bench","Chest","Barbell bench press"), e("incline","Chest","Incline dumbbell press","Weight per dumbbell"), e("fly","Chest","Machine chest fly"),
      e("pulldown","Back","Neutral-grip lat pulldown"), e("pulldown-machine","Back","Machine pulldown"), e("row","Back","Seated cable row"), e("row-machine","Back","Machine row","Weight per side if plate-loaded"),
      e("military","Shoulders","Seated overhead press"), e("upright","Shoulders","Smith machine upright row"), e("lateral","Shoulders","Dumbbell lateral raise","Weight per dumbbell"), e("shrug","Shoulders","Smith machine shrug"),
      e("scott","Arms","Preacher curl"), e("hammer","Arms","Hammer curl"), e("french","Arms","Seated Smith machine triceps extension"), e("dips","Arms","Parallel bar dip"), e("triceps","Arms","Cable triceps pushdown"),
      e("legpress","Legs","Leg press"), e("hack","Legs","Hack squat"), e("hamstring","Legs","Leg curl"), e("quad","Legs","Seated leg extension"), e("calf","Legs","Leg press calf raise"), e("soleus","Legs","Seated calf raise"), e("cardio","Cardio","Cardio")
    ]
}
public struct TrainingPlan: Codable, Equatable, Sendable {
    public var groups:[String]=[]
    public var exercises:[String]=[]
    public init(){}
    public mutating func addGroup(_ group:String)->Bool {
        guard Seed.groups.contains(group) else{return false}
        if !groups.contains(group){groups.append(group)}
        if group=="Cardio",!exercises.contains("cardio"){exercises.append("cardio")}
        return true
    }
    public mutating func addExercise(_ id:String)->Bool{
        guard let exercise=Seed.exercises.first(where:{$0.id==id}) else{return false}
        _ = addGroup(exercise.group)
        if !exercises.contains(id){exercises.append(id)}
        return true
    }
}
public struct Journal: Codable, Sendable {
    public var days:[String:DayLog]=[:];public var tolerance:Double=5
    public var trainingPlans:[String:TrainingPlan]?
    public init(){}
    public func day(_ key:String)->DayLog{days[key] ?? DayLog()}
    @discardableResult public mutating func togglePlanItem(_ id:String,on key:String)->Bool{
        guard CalendarDay.date(key).map(CalendarDay.key)==key else{return false}
        var l=day(key);guard l.togglePlanItem(id) else{return false};days[key]=l;return true
    }
    public func trainingPlan(_ key:String)->TrainingPlan {
        var p=trainingPlans?[key] ?? TrainingPlan()
        for w in day(key).workouts {_ = p.addExercise(w.exerciseID)}
        if day(key).cardio != nil {_ = p.addExercise("cardio")}
        return p
    }
    @discardableResult public mutating func addTrainingItem(_ token:String,to key:String)->Bool{
        guard let date=CalendarDay.date(key),CalendarDay.key(date)==key else{return false}
        var p=trainingPlan(key)
        let accepted:Bool
        if token.hasPrefix("fitfood.group:"){accepted=p.addGroup(String(token.dropFirst("fitfood.group:".count)))}
        else if token.hasPrefix("fitfood.exercise:"){accepted=p.addExercise(String(token.dropFirst("fitfood.exercise:".count)))}
        else{return false}
        guard accepted else{return false}
        if trainingPlans==nil{trainingPlans=[:]}
        trainingPlans?[key]=p;return true
    }
    public mutating func moveTraining(_ key:String,from:Int,to:Int){
        var p=trainingPlan(key);guard p.exercises.indices.contains(from),p.exercises.indices.contains(to),from != to else{return}
        let id=p.exercises.remove(at:from);p.exercises.insert(id,at:to)
        if trainingPlans==nil{trainingPlans=[:]};trainingPlans?[key]=p
    }
    public mutating func clearTrainingPlan(_ key:String){
        trainingPlans?.removeValue(forKey:key)
    }
    public mutating func removeTraining(_ key:String,id:String){
        guard !day(key).workouts.contains(where:{$0.exerciseID==id}),!(id=="cardio" && day(key).cardio != nil) else{return}
        var p=trainingPlan(key);p.exercises.removeAll{$0==id}
        if trainingPlans==nil{trainingPlans=[:]};trainingPlans?[key]=p
    }
    public mutating func removeGroup(_ key:String,group:String){
        var p=trainingPlan(key)
        guard !p.exercises.contains(where:{id in Seed.exercises.first(where:{$0.id==id})?.group==group}) else{return}
        p.groups.removeAll{$0==group};if trainingPlans==nil{trainingPlans=[:]};trainingPlans?[key]=p
    }
    public func history(_ exercise:String,before key:String)->[String:Workout] {
        var out:[String:Workout]=[:];for (d,l) in days where d<key {if let w=l.workouts.first(where:{$0.exerciseID==exercise}){out[d]=w}};return out
    }
    public func verdict(actual:Double,target:Double,complete:Bool)->String {
        guard complete,target>0 else{return "Not evaluated"}
        return abs(actual-target)<=target*tolerance/100 ? "Within your target" : "Outside your target"
    }
    public func week(_ date:Date)->(actual:Nutrition,plannedActual:Nutrition,net:Double,plannedNet:Double,spent:Double,target:Double,completed:Int,planned:Int,verdict:String) {
        let keys=CalendarDay.week(date);let planned=keys.filter{day($0).hasPlan};let completed=planned.filter{day($0).complete}
        let actual=keys.reduce(Nutrition.zero){$0+day($1).totals}
        let plannedActual=planned.reduce(Nutrition.zero){$0+day($1).totals};let completedActual=completed.reduce(0.0){$0+day($1).netCalories}
        return(actual,plannedActual,keys.reduce(0.0){$0+day($1).netCalories},planned.reduce(0.0){$0+day($1).netCalories},keys.reduce(0.0){$0+day($1).spentCalories},planned.reduce(0.0){$0+day($1).target.kcal},completed.count,planned.count,verdict(actual:completedActual,target:planned.reduce(0.0){$0+day($1).target.kcal},complete:!planned.isEmpty && completed.count==planned.count))
    }
}
