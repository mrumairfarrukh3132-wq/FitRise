import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FitRiseApp());
}

const accent = Color(0xFF9B72FF);
const bg = Color(0xFF10111B);

class FitRiseApp extends StatefulWidget {
  const FitRiseApp({super.key});
  @override State<FitRiseApp> createState() => _FitRiseAppState();
}
class _FitRiseAppState extends State<FitRiseApp> {
  bool dark = true;
  @override Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false, title: 'FitRise',
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: dark ? Brightness.dark : Brightness.light),
      scaffoldBackgroundColor: dark ? bg : const Color(0xFFF5F4FA),
      cardTheme: CardThemeData(color: dark ? const Color(0xFF1D1E2B) : Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
    ),
    home: Shell(dark: dark, onTheme: (v) => setState(() => dark = v)),
  );
}

class Shell extends StatefulWidget {
  final bool dark; final ValueChanged<bool> onTheme;
  const Shell({super.key, required this.dark, required this.onTheme});
  @override State<Shell> createState() => _ShellState();
}
class _ShellState extends State<Shell> {
  int index = 0;
  double weight = 56.5, goal = 65;
  int water = 0, sessions = 0;
  List<Map<String,dynamic>> measures = [];
  bool ready = false;
  @override void initState() { super.initState(); restore(); }
  Future<void> restore() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('fitrise');
    if (raw != null) {
      try {
        final d = jsonDecode(raw) as Map<String,dynamic>;
        weight = (d['weight'] as num?)?.toDouble() ?? weight;
        goal = (d['goal'] as num?)?.toDouble() ?? goal;
        water = d['water'] as int? ?? 0;
        sessions = d['sessions'] as int? ?? 0;
        measures = List<Map<String,dynamic>>.from(d['measures'] ?? []);
      } catch (_) {}
    }
    if (mounted) setState(() => ready = true);
  }
  Future<void> persist() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('fitrise', jsonEncode({'weight':weight,'goal':goal,'water':water,'sessions':sessions,'measures':measures}));
  }
  @override Widget build(BuildContext context) {
    if (!ready) return const Scaffold(body: Center(child:CircularProgressIndicator()));
    final pages = [
      Home(weight:weight,goal:goal,water:water,sessions:sessions,addWater:(){setState(()=>water++);persist();},goWorkout:()=>setState(()=>index=2)),
      const Diet(),
      Workout(onDone:(){setState(()=>sessions++);persist();}),
      Progress(weight:weight,goal:goal,measures:measures,onSave:(w,g,m){setState((){weight=w;goal=g;measures=m;});persist();}),
      Settings(dark:widget.dark,onTheme:widget.onTheme),
    ];
    const labels = ['Home','Diet','Workout','Progress','Profile'];
    const icons = [Icons.home_rounded,Icons.restaurant_rounded,Icons.fitness_center_rounded,Icons.insights_rounded,Icons.person_rounded];
    return Scaffold(body:SafeArea(child:IndexedStack(index:index,children:pages)),bottomNavigationBar:NavigationBar(selectedIndex:index,onDestinationSelected:(v)=>setState(()=>index=v),destinations:List.generate(5,(i)=>NavigationDestination(icon:Icon(icons[i]),label:labels[i]))));
  }
}

class Home extends StatelessWidget {
  final double weight,goal; final int water,sessions; final VoidCallback addWater,goWorkout;
  const Home({super.key,required this.weight,required this.goal,required this.water,required this.sessions,required this.addWater,required this.goWorkout});
  @override Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(20),children:[
    Row(children:[Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('FITRISE',style:TextStyle(color:accent,fontWeight:FontWeight.w900,letterSpacing:3)),Text('Your daily rise.',style:Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.bold))]),const Spacer(),const CircleAvatar(backgroundColor:Color(0x338B5CF6),child:Icon(Icons.bolt,color:accent))]),
    const SizedBox(height:20),
    Card(child:Padding(padding:const EdgeInsets.all(20),child:Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('WEIGHT JOURNEY',style:TextStyle(color:accent,fontWeight:FontWeight.bold,fontSize:11)),const SizedBox(height:8),Text('${weight.toStringAsFixed(1)} kg',style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.bold)),Text('Goal ${goal.toStringAsFixed(1)} kg')])),SizedBox(width:82,height:82,child:CircularProgressIndicator(value:(weight/goal).clamp(0.0,1.0),strokeWidth:9,color:accent,backgroundColor:accent.withValues(alpha:.15)))]))),
    const SizedBox(height:12),
    Row(children:[Expanded(child:Stat(icon:Icons.water_drop,color:Colors.lightBlue,value:'$water / 8',label:'Water')),const SizedBox(width:8),Expanded(child:Stat(icon:Icons.fitness_center,color:Colors.orange,value:'$sessions',label:'Sessions')),const SizedBox(width:8),const Expanded(child:Stat(icon:Icons.local_fire_department,color:Colors.deepOrange,value:'Start',label:'Streak'))]),
    const SizedBox(height:22),const Heading('Today’s routine'),
    const Card(child:Column(children:[ListTile(leading:Icon(Icons.restaurant,color:accent),title:Text('Next meal'),subtitle:Text('Yogurt + banana or apple'),trailing:Text('3:45 PM')),Divider(height:1),ListTile(leading:Icon(Icons.fitness_center,color:accent),title:Text('Workout'),subtitle:Text('Beginner home session'),trailing:Text('5:00 PM'))])),
    const SizedBox(height:18),Row(children:[Expanded(child:FilledButton.icon(onPressed:addWater,icon:const Icon(Icons.add),label:const Text('Log water'))),const SizedBox(width:10),Expanded(child:OutlinedButton.icon(onPressed:goWorkout,icon:const Icon(Icons.play_arrow),label:const Text('Workout')))]),
    const SizedBox(height:12),const Card(child:ListTile(leading:Icon(Icons.tips_and_updates,color:accent),title:Text('Consistency beats intensity'),subtitle:Text('Eat regularly, train with good form, and allow recovery days.'))),
  ]);
}
class Stat extends StatelessWidget { final IconData icon;final Color color;final String value,label;const Stat({super.key,required this.icon,required this.color,required this.value,required this.label});@override Widget build(BuildContext context)=>Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[Icon(icon,color:color),const SizedBox(height:7),Text(value,style:const TextStyle(fontWeight:FontWeight.bold)),Text(label,style:Theme.of(context).textTheme.bodySmall)])));}
class Heading extends StatelessWidget {final String text;const Heading(this.text,{super.key});@override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.only(bottom:10),child:Text(text,style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold)));}

class Diet extends StatefulWidget {
  const Diet({super.key});
  @override State<Diet> createState()=>_DietState();
}
class _DietState extends State<Diet> {
  final food=TextEditingController(), calories=TextEditingController(), protein=TextEditingController();
  List<Map<String,dynamic>> entries=[];
  @override void initState(){super.initState();load();}
  @override void dispose(){food.dispose();calories.dispose();protein.dispose();super.dispose();}
  Future<void> load() async {final p=await SharedPreferences.getInstance();final raw=p.getString('fitrise_food_log');if(raw!=null){try{entries=List<Map<String,dynamic>>.from((jsonDecode(raw) as List).map((x)=>Map<String,dynamic>.from(x)));}catch(_){}}if(mounted)setState((){});}
  Future<void> save() async {final p=await SharedPreferences.getInstance();await p.setString('fitrise_food_log',jsonEncode(entries));}
  bool today(Map<String,dynamic> e){final d=DateTime.tryParse(e['date']??'')??DateTime(2000);final n=DateTime.now();return d.year==n.year&&d.month==n.month&&d.day==n.day;}
  void add(){final c=int.tryParse(calories.text),pr=int.tryParse(protein.text);if(food.text.trim().isEmpty||c==null||pr==null||c<0||pr<0)return;setState(()=>entries.add({'name':food.text.trim(),'calories':c,'protein':pr,'date':DateTime.now().toIso8601String()}));food.clear();calories.clear();protein.clear();save();}
  @override Widget build(BuildContext context){
    final todays=entries.where(today).toList();
    final totalC=todays.fold<int>(0,(s,e)=>s+(e['calories'] as num).toInt());
    final totalP=todays.fold<int>(0,(s,e)=>s+(e['protein'] as num).toInt());
    const weightKg=56.5;
    final calorieTarget=(weightKg*34).round(), proteinTarget=(weightKg*1.8).round();
    return ListView(padding:const EdgeInsets.all(20),children:[
      Text('Nutrition',style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.bold)),
      const Text('Affordable Pakistani foods • flexible night-shift meal timing'),const SizedBox(height:14),
      Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('TODAY’S INTAKE',style:TextStyle(color:accent,fontWeight:FontWeight.bold,fontSize:11)),
        const SizedBox(height:8),Text('$totalC / $calorieTarget kcal'),LinearProgressIndicator(value:(totalC/calorieTarget).clamp(0.0,1.0),color:accent),
        const SizedBox(height:12),Text('$totalP / $proteinTarget g protein'),LinearProgressIndicator(value:(totalP/proteinTarget).clamp(0.0,1.0),color:Colors.lightBlue),
        const SizedBox(height:8),const Text('Starting estimate: 34 kcal/kg and 1.8 g protein/kg. Adjust gradually using your 2-week weight trend.',style:TextStyle(fontSize:11))
      ]))),
      const SizedBox(height:14),const Heading('Log food'),
      TextField(controller:food,decoration:const InputDecoration(labelText:'Food / meal name',hintText:'2 eggs, chicken rice, milk')),
      const SizedBox(height:8),Row(children:[Expanded(child:TextField(controller:calories,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Calories'))),const SizedBox(width:8),Expanded(child:TextField(controller:protein,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Protein (g)')))]),
      const SizedBox(height:8),FilledButton.icon(onPressed:add,icon:const Icon(Icons.add),label:const Text('Add food')),
      const SizedBox(height:16),const Heading('Today’s food log'),
      if(todays.isEmpty) const Card(child:Padding(padding:EdgeInsets.all(16),child:Text('No food logged yet. Add your first meal above.'))),
      ...todays.reversed.map((e){final original=entries.indexOf(e);return Card(child:ListTile(title:Text(e['name']),subtitle:Text(e['calories'].toString()+' kcal • '+e['protein'].toString()+' g protein'),trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:(){setState(()=>entries.removeAt(original));save();})));}),
      const SizedBox(height:12),const Heading('Affordable muscle-building foods'),
      const Card(child:Column(children:[ListTile(leading:Icon(Icons.egg_alt,color:accent),title:Text('Eggs + milk'),subtitle:Text('Simple protein-rich options')),Divider(height:1),ListTile(leading:Icon(Icons.rice_bowl,color:accent),title:Text('Daal + rice / roti'),subtitle:Text('Budget-friendly energy and protein')),Divider(height:1),ListTile(leading:Icon(Icons.restaurant,color:accent),title:Text('Chicken + yogurt'),subtitle:Text('Useful additions to main meals'))])),
      const Padding(padding:EdgeInsets.all(8),child:Text('Food calories and protein should be entered from the package or a reliable nutrition reference. The targets are estimates, not medical prescriptions.',style:TextStyle(fontSize:11)))
    ]);
  }
}

class Workout extends StatefulWidget {
  final VoidCallback onDone;
  const Workout({super.key,required this.onDone});
  @override State<Workout> createState()=>_WorkoutState();
}
class _WorkoutState extends State<Workout>{
  int selectedDay=DateTime.now().difference(DateTime(DateTime.now().year,1,1)).inDays%30+1;
  final Set<String> checked={};
  static const weekly=[
    ['Chest + triceps',['Push-ups','Knee push-ups','Wall push-ups','Triceps extensions']],
    ['Legs + calves',['Bodyweight squats','Reverse lunges','Calf raises','Glute bridges']],
    ['Recovery',['Easy walk','Gentle stretching','Shoulder mobility']],
    ['Back + biceps',['Backpack rows','Backpack curls','Reverse snow angels']],
    ['Shoulders + core',['Pike push-up progression','Bottle lateral raises','Dead bug']],
    ['Active recovery',['Easy walk','Hip mobility','Gentle stretching']],
    ['Full rest',['Rest and recover','Hydrate','Sleep routine']],
  ];
  @override Widget build(BuildContext context){
    final week=(selectedDay-1)~/7+1;
    final plan=weekly[(selectedDay-1)%7];
    final tasks=plan[1] as List<String>;
    final reps=week==1?'2 sets • learn controlled form':week==2?'2–3 sets • add 1–2 reps if comfortable':week==3?'3 sets • only if recovery is good':'Maintain clean technique • avoid training to failure';
    final done=tasks.where(checked.contains).length;
    return ListView(padding:const EdgeInsets.all(20),children:[
      Text('30-day workout missions',style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.bold)),
      Text('Day '+selectedDay.toString()+' of 30 • Week '+week.toString()+' • Beginner home plan'),const SizedBox(height:12),
      SizedBox(height:48,child:ListView(scrollDirection:Axis.horizontal,children:List.generate(30,(i)=>Padding(padding:const EdgeInsets.only(right:6),child:ChoiceChip(label:Text((i+1).toString()),selected:selectedDay==i+1,onSelected:(_)=>setState(()=>selectedDay=i+1)))))),
      Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(plan[0] as String,style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.bold)),const SizedBox(height:6),Text(reps),const SizedBox(height:6),const Text('Warm up for 5 minutes. Move slowly, breathe normally, and stop if you feel sharp pain.',style:TextStyle(fontSize:12))]))),
      ...List.generate(tasks.length,(i)=>Card(child:CheckboxListTile(value:checked.contains(tasks[i]),onChanged:(v)=>setState(()=>v==true?checked.add(tasks[i]):checked.remove(tasks[i])),activeColor:accent,title:Text(tasks[i]),subtitle:Text((selectedDay-1)%7==6?'Recovery task':reps),secondary:CircleAvatar(backgroundColor:accent.withValues(alpha:.14),child:Icon(Icons.fitness_center,color:accent))))),
      Text(done.toString()+' / '+tasks.length.toString()+' tasks completed'),LinearProgressIndicator(value:done/tasks.length,color:accent),
      const SizedBox(height:12),FilledButton.icon(onPressed:done==tasks.length?(){widget.onDone();ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Workout mission completed.')));}:null,icon:const Icon(Icons.check_circle),label:const Text('Complete mission')),
      const SizedBox(height:10),const Card(child:ListTile(leading:Icon(Icons.health_and_safety,color:accent),title:Text('Recovery matters'),subtitle:Text('Take rest days. Do not increase reps if form breaks down. Sharp pain, dizziness or unusual breathlessness means stop.'))),
      const Card(child:ListTile(leading:Icon(Icons.ondemand_video,color:accent),title:Text('Exercise video demonstrations'),subtitle:Text('Verified demonstration links will be added after checking that each video matches the exercise.'))),
    ]);
  }
}

class Progress extends StatefulWidget {
  final double weight,goal;final List<Map<String,dynamic>> measures;final void Function(double,double,List<Map<String,dynamic>>) onSave;
  const Progress({super.key,required this.weight,required this.goal,required this.measures,required this.onSave});
  @override State<Progress> createState()=>_ProgressState();
}
class _ProgressState extends State<Progress>{
  final w=TextEditingController(),g=TextEditingController(),name=TextEditingController(),value=TextEditingController();
  @override void dispose(){w.dispose();g.dispose();name.dispose();value.dispose();super.dispose();}
  void save(){final nw=double.tryParse(w.text)??widget.weight;final ng=double.tryParse(g.text)??widget.goal;widget.onSave(nw,ng,widget.measures);w.clear();g.clear();}
  @override Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(20),children:[
    Text('Progress',style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.bold)),const SizedBox(height:12),
    Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Current: ${widget.weight} kg  •  Goal: ${widget.goal} kg',style:const TextStyle(fontWeight:FontWeight.bold)),TextField(controller:w,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'New weight (kg)')),TextField(controller:g,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Goal weight (kg)')),const SizedBox(height:8),FilledButton(onPressed:save,child:const Text('Save weight'))]))),
    const SizedBox(height:14),const Heading('Body measurements'),
    TextField(controller:name,decoration:const InputDecoration(labelText:'Measurement (e.g. chest, left arm, waist)')),TextField(controller:value,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Centimetres')),
    FilledButton(onPressed:(){final v=double.tryParse(value.text);if(name.text.trim().isNotEmpty&&v!=null){final list=[...widget.measures,{'name':name.text.trim(),'value':v,'date':DateTime.now().toIso8601String()}];widget.onSave(widget.weight,widget.goal,list);name.clear();value.clear();setState((){});}},child:const Text('Add measurement')),
    const SizedBox(height:12),...widget.measures.reversed.take(20).map((m)=>ListTile(title:Text('${m['name']} • ${m['value']} cm'),subtitle:Text((m['date']??'').toString().split('T').first))),
  ]);
}

class Settings extends StatelessWidget {
  final bool dark;final ValueChanged<bool> onTheme;const Settings({super.key,required this.dark,required this.onTheme});
  @override Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(20),children:[
    Text('Profile & settings',style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.bold)),
    const Card(child:ListTile(leading:CircleAvatar(child:Icon(Icons.person)),title:Text('Fitness profile'),subtitle:Text('Beginner • Home workouts • Muscle building'))),
    Card(child:SwitchListTile(value:dark,onChanged:onTheme,title:const Text('Dark appearance'),secondary:const Icon(Icons.dark_mode))),
    const Card(child:ListTile(leading:Icon(Icons.alarm,color:accent),title:Text('Suggested reminder schedule'),subtitle:Text('Wake 3:30 PM • Workout 5:00 PM • Meals • Sleep prep 4:30 AM'))),
    const Card(child:ListTile(leading:Icon(Icons.backup,color:accent),title:Text('Local backup'),subtitle:Text('Backup and restore controls are being added before release.'))),
    const Padding(padding:EdgeInsets.all(12),child:Text('Your fitness data is stored locally on this device. This app provides educational guidance and does not replace medical advice.',style:TextStyle(fontSize:12))),
  ]);
}
