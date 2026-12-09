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

class Diet extends StatelessWidget {
  const Diet({super.key});
  static const meals=[['3:45 PM','Yogurt + banana','1 bowl yogurt and 1 banana'],['6:30 PM','Post-workout','Rice + eggs or chicken'],['9:30 PM','Dinner','Chicken/fish + 2 rotis + vegetables'],['12:30 AM','Night meal','2 rotis + lentils or curry'],['2:30 AM','Before sleep','1 glass milk + fruit']];
  @override Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(20),children:[
    Text('Nutrition',style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.bold)),const Text('Affordable Pakistani foods • night-shift routine'),const SizedBox(height:16),
    const Card(child:Padding(padding:EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('STARTING PROTEIN GUIDE',style:TextStyle(color:accent,fontWeight:FontWeight.bold,fontSize:11)),Text('90–110 g / day',style:TextStyle(fontSize:26,fontWeight:FontWeight.bold)),Text('Adjust portions gradually according to appetite and progress.')]))),
    const SizedBox(height:12),const Heading('Daily meal plan'),
    ...meals.map((m)=>Card(child:ListTile(leading:const CircleAvatar(child:Icon(Icons.restaurant,color:accent)),title:Text(m[1]),subtitle:Text(m[2]),trailing:Text(m[0],style:const TextStyle(color:accent,fontWeight:FontWeight.bold))))),
    const Card(child:ListTile(leading:Icon(Icons.info_outline,color:accent),title:Text('Food choices'),subtitle:Text('Eggs, milk, yogurt, chicken, fish, lentils, rice, roti, bananas, apples and vegetables. Supplements are not compulsory.'))),
  ]);
}

class Workout extends StatefulWidget {final VoidCallback onDone;const Workout({super.key,required this.onDone});@override State<Workout> createState()=>_WorkoutState();}
class _WorkoutState extends State<Workout>{
  int day=DateTime.now().weekday-1;final Set<String> checked={};
  final plans=[
    ['Monday • Chest + Triceps',['Push-ups — 3 × 6–10','Knee push-ups — 2 × 8–12','Wall push-ups — 2 × 12','Triceps extensions — 2 × 10']],
    ['Tuesday • Legs + Calves',['Squats — 3 × 10','Reverse lunges — 2 × 8 each leg','Calf raises — 3 × 15','Glute bridges — 3 × 12']],
    ['Wednesday • Recovery',['Gentle stretching — 10 min','Shoulder and hip mobility — 5 min','Easy walk — 10 min']],
    ['Thursday • Back + Biceps',['Backpack rows — 3 × 10','Backpack biceps curls — 2 × 10','Hammer curls — 2 × 10']],
    ['Friday • Shoulders + Arms',['Pike push-up progression — 2 × 6','Lateral raises with light bottles — 2 × 12','Close-grip wall push-ups — 2 × 10']],
    ['Saturday • Active recovery',['Easy walk — 15–20 min','Gentle stretching — 5 min']],
    ['Sunday • Full rest',['Rest, hydrate and recover']],
  ];
  @override Widget build(BuildContext context){final p=plans[day];final tasks=p[1] as List<String>;return ListView(padding:const EdgeInsets.all(20),children:[
    Text('Workout mission',style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.bold)),const Text('Beginner • Home-based • 30-day foundation'),const SizedBox(height:14),
    SizedBox(height:44,child:ListView(scrollDirection:Axis.horizontal,children:List.generate(7,(i)=>Padding(padding:const EdgeInsets.only(right:7),child:ChoiceChip(label:Text(['MON','TUE','WED','THU','FRI','SAT','SUN'][i]),selected:day==i,onSelected:(_)=>setState(()=>day=i)))))),
    Card(child:Padding(padding:const EdgeInsets.all(16),child:Text(p[0] as String,style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.bold)))),
    ...tasks.map((t)=>Card(child:CheckboxListTile(value:checked.contains(t),onChanged:(v)=>setState(()=>v==true?checked.add(t):checked.remove(t)),activeColor:accent,title:Text(t),subtitle:const Text('Controlled movement • breathe normally')))),
    Text('${checked.length} / ${tasks.length} completed'),LinearProgressIndicator(value:checked.length/tasks.length,color:accent),
    const SizedBox(height:14),FilledButton.icon(onPressed:checked.isEmpty?null:(){widget.onDone();ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Session saved on this device.')));},icon:const Icon(Icons.check),label:const Text('Save session')),
    const SizedBox(height:10),const Text('Warm up for 5 minutes. Stop if you feel sharp pain. Exercise demonstration videos are not linked until verified working sources are available.',style:TextStyle(fontSize:12)),
  ]);}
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
