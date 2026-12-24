// ignore_for_file: prefer_interpolation_to_compose_strings, unnecessary_underscores
import 'data/quiz_database.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:async';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'dart:io';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';
import 'data/app_database.dart';
import 'services/match_notification_service.dart';
import 'services/fixture_discovery_service.dart';
import 'services/groq_fixture_service.dart';
import 'models/user_level_config.dart';
import 'pages/quiz_participants_page.dart';
import 'pages/damarage_sheet_page.dart';
import 'ui/sales_chart_card.dart';
import 'pages/activity_center_page.dart';
import 'pages/quick_entry_sheet.dart';
import 'pages/insights_page.dart';
import 'pages/global_search_page.dart';
import 'pages/dashboard_layout_page.dart';
import 'pages/google_drive_backup_page.dart';
import 'pages/cash_manager_page.dart';
import 'services/report_row_filter.dart';


class AppDropdownField<T> extends StatelessWidget {
  const AppDropdownField({super.key, required this.initialValue, required this.items, required this.onChanged, required this.decoration, this.isExpanded = true});
  final T? initialValue;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final InputDecoration decoration;
  final bool isExpanded;
  String _label(Widget child) => child is Text ? (child.data ?? '') : child.toString();
  Future<void> _open(BuildContext context) async {
    if (onChanged == null) return;
    final chosen = await showModalBottomSheet<Object?>(context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => _AppDropdownSheet<T>(title: decoration.labelText ?? 'Select option', items: items, initialValue: initialValue, label: _label));
    if (chosen != null) onChanged!(chosen as T);
  }
  @override
  Widget build(BuildContext context) {
    DropdownMenuItem<T>? selected;
    for (final item in items) { if (item.value == initialValue) { selected = item; break; } }
    return InkWell(borderRadius: BorderRadius.circular(14), onTap: () => _open(context),
      child: InputDecorator(decoration: decoration.copyWith(suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded), enabled: onChanged != null),
        isEmpty: selected == null, child: selected == null ? const SizedBox(height: 20) :
          DefaultTextStyle(style: Theme.of(context).textTheme.bodyLarge ?? const TextStyle(), child: selected.child)));
  }
}
class _AppDropdownSheet<T> extends StatefulWidget {
  const _AppDropdownSheet({required this.title, required this.items, required this.initialValue, required this.label});
  final String title; final List<DropdownMenuItem<T>> items; final T? initialValue; final String Function(Widget) label;
  @override State<_AppDropdownSheet<T>> createState() => _AppDropdownSheetState<T>();
}
class _AppDropdownSheetState<T> extends State<_AppDropdownSheet<T>> {
  late T? selected = widget.initialValue; String query = '';
  @override Widget build(BuildContext context) {
    final filtered = widget.items.where((e) => widget.label(e.child).toLowerCase().contains(query.toLowerCase())).toList();
    return SafeArea(child: Container(constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .82),
      padding: const EdgeInsets.fromLTRB(20,12,20,20),
      decoration: const BoxDecoration(color: Colors.white,borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      child: Column(mainAxisSize: MainAxisSize.min,children:[
        Center(child:Container(width:42,height:4,decoration:BoxDecoration(color:const Color(0xFFD5D9E0),borderRadius:BorderRadius.circular(8)))),
        const SizedBox(height:18),
        Row(children:[Expanded(child:Text(widget.title,style:const TextStyle(fontSize:19,fontWeight:FontWeight.w800,color:Color(0xFF18202B)))),IconButton(onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.close_rounded))]),
        TextField(onChanged:(v)=>setState(()=>query=v),decoration:InputDecoration(hintText:'Search '+widget.title.toLowerCase(),prefixIcon:const Icon(Icons.search_rounded),filled:true,fillColor:const Color(0xFFF2F3F6),border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none))),
        const SizedBox(height:10),
        Flexible(child:ListView.builder(shrinkWrap:true,itemCount:filtered.length,itemBuilder:(context,index){
          final item=filtered[index]; final active=item.value==selected;
          return InkWell(onTap:item.enabled?()=>setState(()=>selected=item.value):null,borderRadius:BorderRadius.circular(15),
            child:Container(margin:const EdgeInsets.only(bottom:5),padding:const EdgeInsets.symmetric(horizontal:12,vertical:13),
              decoration:BoxDecoration(color:active?const Color(0xFFFFF0E7):Colors.transparent,borderRadius:BorderRadius.circular(15)),
              child:Row(children:[Expanded(child:DefaultTextStyle(style:TextStyle(fontSize:15,fontWeight:active?FontWeight.w700:FontWeight.w500,color:active?const Color(0xFFE85D16):const Color(0xFF18202B)),child:item.child)),
                if(active) const CircleAvatar(radius:13,backgroundColor:Color(0xFFF36B21),child:Icon(Icons.check,size:17,color:Colors.white))
                else Container(width:26,height:26,decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:const Color(0xFFCDD2DC),width:2)))])));
        })),
        const SizedBox(height:12),
        SizedBox(width:double.infinity,height:54,child:ElevatedButton(style:ElevatedButton.styleFrom(backgroundColor:const Color(0xFFF36B21),foregroundColor:Colors.white,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16))),
          onPressed:selected==null?null:()=>Navigator.pop(context,selected),child:const Text('Confirm',style:TextStyle(fontWeight:FontWeight.w800)))),
      ])));
  }
}
class AppDatePicker {
  static Future<DateTime?> show({required BuildContext context,required DateTime initialDate,required DateTime firstDate,required DateTime lastDate,String? helpText}) =>
    showModalBottomSheet<DateTime>(context:context,isScrollControlled:true,backgroundColor:Colors.transparent,
      builder:(_)=>_AppDateSheet(initialDate:initialDate,firstDate:firstDate,lastDate:lastDate,title:helpText??'Pick a date'));
}
class _AppDateSheet extends StatefulWidget {
  const _AppDateSheet({required this.initialDate,required this.firstDate,required this.lastDate,required this.title});
  final DateTime initialDate,firstDate,lastDate; final String title;
  @override State<_AppDateSheet> createState()=>_AppDateSheetState();
}
class _AppDateSheetState extends State<_AppDateSheet> {
  late DateTime selected=DateTime(widget.initialDate.year,widget.initialDate.month,widget.initialDate.day);
  late DateTime month=DateTime(selected.year,selected.month);
  @override Widget build(BuildContext context) {
    final count=DateUtils.getDaysInMonth(month.year,month.month);
    final offset=DateTime(month.year,month.month,1).weekday%7;
    final cells=((offset+count+6)~/7)*7;
    final now=DateTime.now();
    final shortcuts=<String,DateTime>{'Today':now,'Tomorrow':now.add(const Duration(days:1)),'In 3 days':now.add(const Duration(days:3)),'Next week':now.add(const Duration(days:7))};
    final canPrev=DateTime(month.year,month.month-1).isAfter(DateTime(widget.firstDate.year,widget.firstDate.month-1));
    final canNext=DateTime(month.year,month.month+1).isBefore(DateTime(widget.lastDate.year,widget.lastDate.month+2));
    return SafeArea(child:Container(padding:const EdgeInsets.fromLTRB(20,12,20,20),
      decoration:const BoxDecoration(color:Colors.white,borderRadius:BorderRadius.vertical(top:Radius.circular(28))),
      child:Column(mainAxisSize:MainAxisSize.min,children:[
        Center(child:Container(width:42,height:4,decoration:BoxDecoration(color:const Color(0xFFD5D9E0),borderRadius:BorderRadius.circular(8)))),
        const SizedBox(height:18),
        Row(children:[Expanded(child:Text(widget.title,style:const TextStyle(fontSize:19,fontWeight:FontWeight.w800,color:Color(0xFF18202B)))),IconButton(onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.close_rounded))]),
        Wrap(spacing:6,children:shortcuts.entries.map((e)=>ActionChip(label:Text(e.key),backgroundColor:const Color(0xFFF2F3F6),onPressed:(){
          final d=DateTime(e.value.year,e.value.month,e.value.day);
          if(!d.isBefore(widget.firstDate)&&!d.isAfter(widget.lastDate)) setState(() { selected=d; month=DateTime(d.year,d.month); });
        })).toList()),
        const SizedBox(height:10),
        Row(children:[Expanded(child:Text(DateFormat('MMMM yyyy').format(month),style:const TextStyle(fontSize:16,fontWeight:FontWeight.w800,color:Color(0xFF18202B)))),
          IconButton(onPressed:canPrev?()=>setState(()=>month=DateTime(month.year,month.month-1)):null,icon:const Icon(Icons.chevron_left_rounded)),
          IconButton(onPressed:canNext?()=>setState(()=>month=DateTime(month.year,month.month+1)):null,icon:const Icon(Icons.chevron_right_rounded))]),
        Row(children:['S','M','T','W','T','F','S'].map((d)=>Expanded(child:Center(child:Text(d,style:const TextStyle(color:Color(0xFF7C8490),fontWeight:FontWeight.w700))))).toList()),
        const SizedBox(height:7),
        GridView.builder(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:7,mainAxisSpacing:4,crossAxisSpacing:4),itemCount:cells,itemBuilder:(_,i){
          final day=i-offset+1; if(day<1||day>count)return const SizedBox();
          final date=DateTime(month.year,month.month,day);
          final disabled=date.isBefore(widget.firstDate)||date.isAfter(widget.lastDate);
          final active=DateUtils.isSameDay(date,selected); final today=DateUtils.isSameDay(date,now);
          return InkWell(onTap:disabled?null:()=>setState(()=>selected=date),borderRadius:BorderRadius.circular(13),
            child:Container(decoration:BoxDecoration(color:active?const Color(0xFFF36B21):today?const Color(0xFFFFF0E7):Colors.transparent,borderRadius:BorderRadius.circular(13)),alignment:Alignment.center,
              child:Text(day.toString(),style:TextStyle(fontWeight:active||today?FontWeight.w800:FontWeight.w500,color:disabled?const Color(0xFFBFC4CE):active?Colors.white:today?const Color(0xFFE85D16):const Color(0xFF27313D)))));
        }),
        const SizedBox(height:16),
        SizedBox(width:double.infinity,height:54,child:ElevatedButton(style:ElevatedButton.styleFrom(backgroundColor:const Color(0xFFF36B21),foregroundColor:Colors.white,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16))),
          onPressed:()=>Navigator.pop(context,selected),child:Text('Set '+DateFormat('EEE, MMM d').format(selected),style:const TextStyle(fontWeight:FontWeight.w800)))),
      ])));
  }
}
class AppTimePicker {
  static Future<TimeOfDay?> show({required BuildContext context,required TimeOfDay initialTime,String? helpText}) =>
    showModalBottomSheet<TimeOfDay>(context:context,isScrollControlled:true,backgroundColor:Colors.transparent,builder:(_)=>_AppTimeSheet(initialTime:initialTime,title:helpText??'Pick a time'));
}
class _AppTimeSheet extends StatefulWidget {
  const _AppTimeSheet({required this.initialTime,required this.title});
  final TimeOfDay initialTime; final String title;
  @override State<_AppTimeSheet> createState()=>_AppTimeSheetState();
}
class _AppTimeSheetState extends State<_AppTimeSheet> {
  late int hour=widget.initialTime.hourOfPeriod==0?12:widget.initialTime.hourOfPeriod;
  late int minute=widget.initialTime.minute;
  late int period=widget.initialTime.period==DayPeriod.am?0:1;
  final hours=List<int>.generate(12,(i)=>i+1); final minutes=List<int>.generate(12,(i)=>i*5);
  void preset(int h,int m,int p) => setState(() { hour=h; minute=m; period=p; });
  @override Widget build(BuildContext context) {
    final presets=[(9,0,0,'9:00 AM'),(12,0,1,'12:00 PM'),(16,30,1,'4:30 PM'),(18,0,1,'6:00 PM')];
    final current=hour.toString().padLeft(2,'0')+':'+minute.toString().padLeft(2,'0')+' '+(period==0?'AM':'PM');
    return SafeArea(child:Container(padding:const EdgeInsets.fromLTRB(20,12,20,20),decoration:const BoxDecoration(color:Colors.white,borderRadius:BorderRadius.vertical(top:Radius.circular(28))),
      child:Column(mainAxisSize:MainAxisSize.min,children:[
        Center(child:Container(width:42,height:4,decoration:BoxDecoration(color:const Color(0xFFD5D9E0),borderRadius:BorderRadius.circular(8)))),
        const SizedBox(height:18),
        Row(children:[Expanded(child:Text(widget.title,style:const TextStyle(fontSize:19,fontWeight:FontWeight.w800,color:Color(0xFF18202B)))),IconButton(onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.close_rounded))]),
        Wrap(spacing:6,children:presets.map((p){
          final ph=(p.$1+11)%12+1; final active=hour==ph&&minute==p.$2&&period==p.$3;
          return ChoiceChip(label:Text(p.$4),selected:active,selectedColor:const Color(0xFFF36B21),labelStyle:TextStyle(color:active?Colors.white:const Color(0xFF626C79),fontWeight:FontWeight.w700),onSelected:(_)=>preset(ph,p.$2,p.$3));
        }).toList()),
        const SizedBox(height:18),
        Container(height:190,decoration:BoxDecoration(color:const Color(0xFFFFF0E7),borderRadius:BorderRadius.circular(18)),child:Row(children:[
          Expanded(child:CupertinoPicker(scrollController:FixedExtentScrollController(initialItem:hour-1),itemExtent:42,onSelectedItemChanged:(i)=>setState(()=>hour=i+1),children:hours.map((v)=>Center(child:Text(v.toString().padLeft(2,'0'),style:const TextStyle(fontSize:24,fontWeight:FontWeight.w700,color:Color(0xFFE85D16))))).toList())),
          Expanded(child:CupertinoPicker(scrollController:FixedExtentScrollController(initialItem:minute~/5),itemExtent:42,onSelectedItemChanged:(i)=>setState(()=>minute=minutes[i]),children:minutes.map((v)=>Center(child:Text(v.toString().padLeft(2,'0'),style:const TextStyle(fontSize:24,fontWeight:FontWeight.w700,color:Color(0xFFE85D16))))).toList())),
          Expanded(child:CupertinoPicker(scrollController:FixedExtentScrollController(initialItem:period),itemExtent:42,onSelectedItemChanged:(i)=>setState(()=>period=i),children:const [Center(child:Text('AM',style:TextStyle(fontSize:23,fontWeight:FontWeight.w700,color:Color(0xFFE85D16)))),Center(child:Text('PM',style:TextStyle(fontSize:23,fontWeight:FontWeight.w700,color:Color(0xFFE85D16))))])),
        ])),
        const SizedBox(height:18),
        SizedBox(width:double.infinity,height:54,child:ElevatedButton(style:ElevatedButton.styleFrom(backgroundColor:const Color(0xFFF36B21),foregroundColor:Colors.white,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16))),
          onPressed:()=>Navigator.pop(context,TimeOfDay(hour:(hour%12)+(period*12),minute:minute)),child:Text('Set '+current,style:const TextStyle(fontWeight:FontWeight.w800)))),
      ])));
  }
}


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Restore alarms before the UI accepts new reminders. This avoids startup
  // scheduling racing with a reminder created immediately after launch.
  try {
    await MatchNotificationService.initializeAndRestore();
  } catch (error, stackTrace) {
    debugPrint('Notification restore failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  runApp(const UserHubApp());
  unawaited(AppDatabase.instance.createDailyBackupIfNeeded().catchError((_) {}));
}

const emerald = Color(0xFFF36B21);
const amber = Color(0xFFF08A36);
const muted = Color(0xFF7C8490);
const panel = Color(0xFFFFFFFF);
const bg = Color(0xFFF4F5F7);
const panelBorder = Color(0xFFE9EBEF);

String normalizeContactChannel(String? preference) {
  switch ((preference ?? '').trim().toLowerCase()) {
    case 'whatsapp':
      return 'WhatsApp';
    case 'phone':
    case 'phone call':
    case 'call':
      return 'Phone call';
    case 'sms':
      return 'SMS';
    case 'imo':
      return 'IMO';
    case 'other':
      return 'Other';
    default:
      return 'WhatsApp';
  }
}

final ThemeData userHubTheme = ThemeData(
  useMaterial3:true, brightness:Brightness.light,
  colorScheme:const ColorScheme.light(primary:emerald,onPrimary:Colors.white,secondary:amber,onSecondary:Colors.white,surface:panel,onSurface:Color(0xFF18202B),error:Color(0xFFD83D4C),onError:Colors.white),
  scaffoldBackgroundColor:bg,canvasColor:bg,
  textTheme:GoogleFonts.interTextTheme(ThemeData.light().textTheme).copyWith(
    displayLarge:GoogleFonts.spaceGrotesk(fontSize:34,fontWeight:FontWeight.w700,color:const Color(0xFF18202B),letterSpacing:0,fontFeatures:const [FontFeature.tabularFigures()]),
    headlineLarge:GoogleFonts.spaceGrotesk(fontSize:30,fontWeight:FontWeight.w700,color:const Color(0xFF18202B),letterSpacing:0),
    headlineMedium:GoogleFonts.spaceGrotesk(fontSize:25,fontWeight:FontWeight.w700,color:const Color(0xFF18202B),letterSpacing:0),
    titleLarge:GoogleFonts.spaceGrotesk(fontSize:18,fontWeight:FontWeight.w700,color:const Color(0xFF18202B),letterSpacing:0),
    titleMedium:GoogleFonts.inter(fontSize:15,fontWeight:FontWeight.w700,color:const Color(0xFF18202B),letterSpacing:0),
    bodyLarge:GoogleFonts.inter(fontSize:15,color:const Color(0xFF27313D),letterSpacing:0),
    bodyMedium:GoogleFonts.inter(fontSize:13,color:muted,letterSpacing:0),
    labelLarge:GoogleFonts.inter(fontSize:13,fontWeight:FontWeight.w700,letterSpacing:0)),
  appBarTheme:const AppBarTheme(backgroundColor:bg,surfaceTintColor:Colors.transparent,elevation:0,foregroundColor:Color(0xFF18202B)),
  cardTheme:CardThemeData(color:panel,elevation:0,margin:EdgeInsets.zero,shadowColor:Color(0x12000000),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(22),side:const BorderSide(color:panelBorder))),
  inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:panel,hintStyle:const TextStyle(color:muted,letterSpacing:0),contentPadding:const EdgeInsets.symmetric(horizontal:18,vertical:17),border:OutlineInputBorder(borderRadius:BorderRadius.circular(18),borderSide:BorderSide.none),enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(18),borderSide:const BorderSide(color:panelBorder)),focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(18),borderSide:const BorderSide(color:emerald,width:1.2))),
  filledButtonTheme:FilledButtonThemeData(style:FilledButton.styleFrom(backgroundColor:emerald,foregroundColor:Colors.white,minimumSize:const Size(48,50),padding:const EdgeInsets.symmetric(horizontal:22,vertical:14),shape:const StadiumBorder(),textStyle:GoogleFonts.inter(fontSize:14,fontWeight:FontWeight.w700,letterSpacing:0))),
  floatingActionButtonTheme:const FloatingActionButtonThemeData(backgroundColor:emerald,foregroundColor:Colors.white,elevation:2,shape:StadiumBorder()),
  navigationBarTheme:NavigationBarThemeData(backgroundColor:panel,indicatorColor:const Color(0xFFFFE6D9),labelBehavior:NavigationDestinationLabelBehavior.alwaysShow,height:76,iconTheme:WidgetStateProperty.resolveWith((states)=>IconThemeData(color:states.contains(WidgetState.selected)?emerald:muted)),labelTextStyle:WidgetStateProperty.resolveWith((states)=>TextStyle(color:states.contains(WidgetState.selected)?emerald:muted,fontSize:11,fontWeight:FontWeight.w600,letterSpacing:0))),
  chipTheme:const ChipThemeData(backgroundColor:Color(0xFFF0F1F4),selectedColor:emerald,side:BorderSide(color:panelBorder),shape:StadiumBorder(),padding:EdgeInsets.symmetric(horizontal:9,vertical:7)),
  dividerColor:panelBorder,
);

class UserHubApp extends StatelessWidget {
  const UserHubApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(title: 'User Hub', debugShowCheckedModeBanner: false, theme: userHubTheme, home: const MainShell());
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override State<MainShell> createState()=>_MainShellState();
}
class _MainShellState extends State<MainShell>{
  int index=0,revision=0;
  void refresh()=>setState(()=>revision++);
  Future<void> openMore()async{await Navigator.of(context).push(MaterialPageRoute(builder:(_)=>const MoreHubPage()));if(mounted)refresh();}
  Future<void> addAction()async{
    final action=await showModalBottomSheet<String>(context:context,backgroundColor:panel,shape:const RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(26))),builder:(ctx)=>SafeArea(child:Padding(padding:const EdgeInsets.fromLTRB(20,18,20,24),child:Column(mainAxisSize:MainAxisSize.min,children:[
      Container(width:42,height:4,decoration:BoxDecoration(color:panelBorder,borderRadius:BorderRadius.circular(4))),const SizedBox(height:18),
      const Text('Add new',style:TextStyle(fontSize:20,fontWeight:FontWeight.w800,color:Color(0xFF18202B))),const SizedBox(height:14),
      _AddActionTile(icon:Icons.bolt_rounded,label:'Smart quick entry',onTap:()=>Navigator.pop(ctx,'quick')),
      _AddActionTile(icon:Icons.person_add_alt_1_rounded,label:'Add user',onTap:()=>Navigator.pop(ctx,'user')),
      _AddActionTile(icon:Icons.account_balance_wallet_outlined,label:'Record daily DP',onTap:()=>Navigator.pop(ctx,'dp')),
      _AddActionTile(icon:Icons.card_giftcard_rounded,label:'Add bonus',onTap:()=>Navigator.pop(ctx,'bonus')),
      _AddActionTile(icon:Icons.person_search_outlined,label:'Add potential customer',onTap:()=>Navigator.pop(ctx,'potential')),
      _AddActionTile(icon:Icons.report_problem_outlined,label:'Create issue',onTap:()=>Navigator.pop(ctx,'issue')),
    ]))));
    if(!mounted||action==null)return;
    if(action=='quick') {
      final quick = await QuickEntrySheet.show(context);
      if (quick != null && mounted) {
        refresh();
        showQuickEntryUndo(context, quick, refresh);
      }
      return;
    }
    bool? saved;
    if(action=='user') { saved=await showDialog<bool>(context:context,builder:(_)=>const UserFormDialog()); }
    else if(action=='dp') { saved=await showDialog<bool>(context:context,builder:(_)=>const DpEntryDialog()); }
    else if(action=='bonus') { saved=await showDialog<bool>(context:context,builder:(_)=>const BonusEntryDialog()); }
    else if(action=='potential') { saved=await showDialog<bool>(context:context,builder:(_)=>const PotentialUserDialog()); }
    else if(action=='issue'){final users=await AppDatabase.instance.getUsers();if(!mounted)return;saved=await showDialog<bool>(context:context,builder:(_)=>CustomerIssueDialog(users:users));}
    if(saved==true&&mounted)refresh();
  }
  @override Widget build(BuildContext context){
    final pages=[DashboardPage(key:ValueKey('home-$revision'),onChanged:refresh),UsersPage(key:ValueKey('users-$revision'),onChanged:refresh),BonusPage(key:ValueKey('bonus-$revision'),onChanged:refresh),CustomerIssuesPage(key:ValueKey('issues-$revision'))];
    const titles=['Dashboard','Users','Bonus','Issues'];
    return Scaffold(
      appBar:AppBar(toolbarHeight:76,title:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('UserHub',style:TextStyle(fontSize:12,color:emerald,fontWeight:FontWeight.w800,letterSpacing:.2)),Text(titles[index],style:Theme.of(context).textTheme.headlineMedium)]),
        actions:[IconButton(tooltip:'More tools and settings',onPressed:openMore,icon:const Icon(Icons.grid_view_rounded),style:IconButton.styleFrom(backgroundColor:panel,foregroundColor:const Color(0xFF27313D),fixedSize:const Size(44,44))),const SizedBox(width:14)]),
      body:AnimatedSwitcher(duration:const Duration(milliseconds:220),child:pages[index]),
      bottomNavigationBar:Padding(padding:const EdgeInsets.fromLTRB(12,0,12,10),child:ClipRRect(borderRadius:BorderRadius.circular(24),child:NavigationBar(
        selectedIndex:index<2?index:index+1,
        onDestinationSelected:(v){if(v==2){addAction();return;}setState(()=>index=v<2?v:v-1);},
        destinations:const[
          NavigationDestination(icon:Icon(Icons.grid_view_outlined),selectedIcon:Icon(Icons.grid_view_rounded),label:'Dashboard'),
          NavigationDestination(icon:Icon(Icons.people_outline_rounded),selectedIcon:Icon(Icons.people_rounded),label:'Users'),
          NavigationDestination(icon:Icon(Icons.add_circle_rounded,size:34),selectedIcon:Icon(Icons.add_circle_rounded,size:34),label:'Add New'),
          NavigationDestination(icon:Icon(Icons.card_giftcard_outlined),selectedIcon:Icon(Icons.card_giftcard_rounded),label:'Bonus'),
          NavigationDestination(icon:Icon(Icons.warning_amber_rounded),selectedIcon:Icon(Icons.warning_rounded),label:'Issues'),
        ]))),
    );
  }
}
class _AddActionTile extends StatelessWidget{
  const _AddActionTile({required this.icon,required this.label,required this.onTap});
  final IconData icon;final String label;final VoidCallback onTap;
  @override Widget build(BuildContext context)=>ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:8),leading:CircleAvatar(backgroundColor:const Color(0xFFFFE6D9),child:Icon(icon,color:emerald)),title:Text(label,style:const TextStyle(fontWeight:FontWeight.w700,color:Color(0xFF27313D))),trailing:const Icon(Icons.chevron_right_rounded,color:muted),onTap:onTap);
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, required this.onChanged, this.useGoogleFonts = true});
  final VoidCallback onChanged;
  final bool useGoogleFonts;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month);
    final nextMonth = DateTime(now.year, now.month + 1);
    return FutureBuilder<List<Object?>>(
      future: Future.wait<Object?>([
        AppDatabase.instance.getActivityStatusUsers(),
        AppDatabase.instance.todayBonusTotal(),
        AppDatabase.instance.todayDpTotal(),
        AppDatabase.instance.countFollowUpsDue(),
        AppDatabase.instance.countOpenCustomerIssues(),
        AppDatabase.instance.getDpChartRows(
          from: DateTime(now.year - 1, 1, 1),
          until: DateTime(now.year, now.month, now.day + 1),
        ),
        AppDatabase.instance.getReportTotals(monthStart, nextMonth),
        AppDatabase.instance.todayContactMetrics(),
        AppDatabase.instance.todayDpTransactions(),
        AppDatabase.instance.countUsers(),
        AppDatabase.instance.getUnifiedActivityEvents(limit: 20),
        QuizDatabase.instance.getActivityEvents(limit: 20),
      ]),
      builder: (context, snap) {
        if (snap.hasError) {
          debugPrint('Dashboard data load failed: ${snap.error}');
          return const EmptyState(title: 'Dashboard unavailable', subtitle: 'Refresh the app and try again.');
        }
        final d = snap.data;
        final activity = d?[0] as List<Map<String, Object?>>? ?? const [];
        final active = activity.where((r) => r['activity_status'] == 'Active').length;
        final attention = (d?[3] as num?)?.toInt() ?? 0;
        final issues = (d?[4] as num?)?.toInt() ?? 0;
        final bonus = (d?[1] as num?)?.toDouble() ?? 0;
        final dpToday = (d?[2] as num?)?.toDouble() ?? 0;
        final dpRows = d?[5] as List<Map<String, Object?>>? ?? const [];
        final totals = d?[6] as Map<String, num>?;
        final contacts = d?[7] as Map<String, int>? ?? const {};
        final dpTransactions = (d?[8] as num?)?.toInt() ?? 0;
        final totalUsers = (d?[9] as num?)?.toInt() ?? 0;
        final feed = <Map<String, Object?>>[
          ...(d?[10] as List<Map<String, Object?>>? ?? const []),
          ...(d?[11] as List<Map<String, Object?>>? ?? const []),
        ]..sort((a, b) => (b['created_at'] as String? ?? b['event_date'] as String? ?? '')
            .compareTo(a['created_at'] as String? ?? a['event_date'] as String? ?? ''));
        final recent = feed.take(5).map((event) => <String, Object?>{
          'kind': event['title'] ?? event['kind'],
          'name': event['name'],
          'date': event['created_at'] ?? event['event_date'],
          'amount': event['amount'],
          'detail': event['detail'],
          'user_id': event['user_id'],
        }).toList();

        final sections = <String, Widget>{
          'metrics': Column(children: [
            Row(children: [
              Expanded(child: _DesignMetricCard(useGoogleFonts: useGoogleFonts, label: 'Active DP Users', value: '$active', foot: 'DP in last 3 days', icon: Icons.people_alt_outlined, tint: const Color(0xFFE8F7EF), iconColor: const Color(0xFF1B9B59), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ActivityStatusPage())))),
              const SizedBox(width: 12),
              Expanded(child: _DesignMetricCard(useGoogleFonts: useGoogleFonts, label: 'Bonus Today', value: '${bonus.toStringAsFixed(bonus % 1 == 0 ? 0 : 2)} coins', foot: '${totals?['bonus_count'] ?? 0} records this month', icon: Icons.card_giftcard_outlined, tint: const Color(0xFFFFF0E7), iconColor: emerald, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => BonusPage(onChanged: onChanged))))),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _DesignMetricCard(useGoogleFonts: useGoogleFonts, label: 'Need Attention', value: '$attention', foot: 'Follow-up due', icon: Icons.notifications_active_outlined, tint: const Color(0xFFFFF0E7), iconColor: const Color(0xFFE87524), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FollowUpsPage())))),
              const SizedBox(width: 12),
              Expanded(child: _DesignMetricCard(useGoogleFonts: useGoogleFonts, label: 'Open Issues', value: '$issues', foot: 'Need action', icon: Icons.warning_amber_rounded, tint: const Color(0xFFEAF0FF), iconColor: const Color(0xFF3569D4), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CustomerIssuesPage())))),
            ]),
            const SizedBox(height: 12),
            _DesignMetricCard(useGoogleFonts: useGoogleFonts, label: 'DP Today', value: '${dpToday.toStringAsFixed(dpToday % 1 == 0 ? 0 : 2)} coins', foot: 'Total DP recorded today · Tap to view records', icon: Icons.account_balance_wallet_outlined, tint: const Color(0xFFEAF0FF), iconColor: const Color(0xFF3569D4), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ActivityPage()))),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _DesignMetricCard(useGoogleFonts: useGoogleFonts, label: 'DP Transactions', value: '$dpTransactions', foot: 'Entries recorded today', icon: Icons.receipt_long_outlined, tint: const Color(0xFFEAF0FF), iconColor: const Color(0xFF3569D4), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ActivityCenterPage(initialFilter: 'DP', initialRange: 'Today', onOpenUser: (id) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => UserProfilePage(userId: id, onChanged: onChanged)))))))),
              const SizedBox(width: 12),
              Expanded(child: _DesignMetricCard(useGoogleFonts: useGoogleFonts, label: 'Contacted Today', value: '${contacts['contacted'] ?? 0}/$totalUsers', foot: '${contacts['not_contacted'] ?? 0} not contacted', icon: Icons.chat_bubble_outline_rounded, tint: const Color(0xFFE8F7EF), iconColor: const Color(0xFF238653), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ActivityCenterPage(initialFilter: 'Contact', initialRange: 'Today', onOpenUser: (id) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => UserProfilePage(userId: id, onChanged: onChanged)))))))),
            ]),
          ]),
          'new_users': Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PotentialUsersPage()),
              ),
              child: const Padding(
                padding: EdgeInsets.all(16),
                child: Row(children: [
                  CircleAvatar(
                    backgroundColor: Color(0xFFE8F7EF),
                    child: Icon(Icons.person_search_rounded, color: Color(0xFF238653)),
                  ),
                  SizedBox(width: 12),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('New User Center', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF18202B))),
                      SizedBox(height: 3),
                      Text('Add prospects, record contacts and follow first-DP progress', style: TextStyle(color: muted, fontSize: 11)),
                    ],
                  )),
                  Icon(Icons.chevron_right_rounded, color: muted),
                ]),
              ),
            ),
          ),
          'sales': Column(children: [
            SalesChartCard(entries: dpRows, loading: snap.connectionState == ConnectionState.waiting),
          ]),
          'analytics': Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.insights_rounded)),
              title: const Text('Advanced Analytics', style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: const Text('Date comparisons, user rankings, DP consistency, bonus mix and growth'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InsightsPage())),
            ),
          ),
          'activity': Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SectionHeading('Recent Activity', trailing: 'View All', onTrailingTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ActivityCenterPage(onOpenUser: (id) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => UserProfilePage(userId: id, onChanged: onChanged))))))),
            const SizedBox(height: 10),
            if (snap.connectionState == ConnectionState.waiting)
              const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
            else if (recent.isEmpty)
              const EmptyState(title: 'No recent activity', subtitle: 'DP, bonuses, contacts, tasks and quiz activity will appear here.', compact: true)
            else
              ...recent.map((event) => _DesignRecentTile(event: event)),
          ]),
          'quick': Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: () async {
              final ok = await showDialog<bool>(context: context, builder: (_) => const DpEntryDialog());
              if (ok == true) onChanged();
            }, icon: const Icon(Icons.add), label: const Text('Record DP'))),
            const SizedBox(width: 10),
            Expanded(child: FilledButton.icon(onPressed: () async {
              final ok = await showDialog<bool>(context: context, builder: (_) => const BonusEntryDialog());
              if (ok == true) onChanged();
            }, icon: const Icon(Icons.card_giftcard), label: const Text('Add Bonus'))),
          ]),
        };

        return FutureBuilder<SharedPreferences>(
          future: SharedPreferences.getInstance(),
          builder: (context, preferenceSnap) {
            final prefs = preferenceSnap.data;
            const defaults = ['metrics', 'new_users', 'sales', 'activity', 'analytics', 'quick'];
            final savedOrder = prefs?.getStringList('user_hub_dashboard_order') ?? defaults;
            final hidden = prefs?.getStringList('user_hub_dashboard_hidden')?.toSet() ?? <String>{};
            final pinned = prefs?.getStringList('user_hub_dashboard_pinned')?.toSet() ?? <String>{};
            final ordered = <String>[
              ...pinned.where(sections.containsKey),
              ...savedOrder.where((id) => sections.containsKey(id) && !pinned.contains(id)),
              ...sections.keys.where((id) => !savedOrder.contains(id) && !pinned.contains(id)),
            ];
            final unique = ordered.toSet().toList();
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
              children: [
                if (preferenceSnap.connectionState == ConnectionState.waiting)
                  const LinearProgressIndicator(minHeight: 2),
                for (final id in unique)
                  if (!hidden.contains(id)) ...[
                    sections[id]!,
                    const SizedBox(height: 16),
                  ],
              ],
            );
          },
        );
      },
    );
  }
}

class _DesignMetricCard extends StatelessWidget{
  const _DesignMetricCard({required this.label,required this.value,required this.foot,required this.icon,required this.tint,required this.iconColor,this.onTap, this.useGoogleFonts = true});
  final String label,value,foot;final IconData icon;final Color tint,iconColor;final VoidCallback? onTap;final bool useGoogleFonts;
  @override Widget build(BuildContext context)=>Card(clipBehavior:Clip.antiAlias,child:InkWell(onTap:onTap,child:Padding(padding:const EdgeInsets.all(15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[Expanded(child:Text(label,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:muted,fontSize:12,fontWeight:FontWeight.w600))),const Icon(Icons.more_horiz,color:muted,size:19)]),
    const SizedBox(height:10),Text(value,maxLines:1,overflow:TextOverflow.ellipsis,style: useGoogleFonts ? GoogleFonts.spaceGrotesk(fontSize:27,fontWeight:FontWeight.w800,color:const Color(0xFF18202B)) : const TextStyle(fontSize:27,fontWeight:FontWeight.w800,color:Color(0xFF18202B))),
    const SizedBox(height:8),Row(children:[Icon(icon,size:14,color:iconColor),const SizedBox(width:5),Expanded(child:Text(foot,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:muted,fontSize:10)))]),
  ]))));
}
class _DesignRecentTile extends StatelessWidget{
  const _DesignRecentTile({required this.event});final Map<String,Object?> event;
  @override Widget build(BuildContext context){
    final raw=event['date'] as String? ?? '',date=DateTime.tryParse(raw)?.toLocal(),ago=date==null?'':_timeSinceContact(date.toIso8601String());
    final amount=(event['amount'] as num?)?.toDouble()??0;
    return Card(margin:const EdgeInsets.only(bottom:8),child:ListTile(
      leading:CircleAvatar(backgroundColor:const Color(0xFFFFE6D9),child:Icon(event['kind']=='DP recorded'?Icons.account_balance_wallet_outlined:Icons.card_giftcard_outlined,color:emerald)),
      title:Text(event['kind'] as String,style:const TextStyle(fontWeight:FontWeight.w800,color:Color(0xFF18202B))),
      subtitle:Text('${event['name']??'User'} · ${amount.toStringAsFixed(amount%1==0?0:2)} coins',style:const TextStyle(color:muted)),
      trailing:Column(mainAxisAlignment:MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.end,children:[const Icon(Icons.chevron_right_rounded,color:muted,size:19),if(ago.isNotEmpty)Text(ago,style:const TextStyle(color:muted,fontSize:10))]),
    ));
  }
}
class HeroKpiCard extends StatelessWidget {
  const HeroKpiCard({super.key, required this.label, required this.value, required this.delta, required this.sparkline, required this.loading});
  final String label; final num value; final double? delta; final List<double> sparkline; final bool loading;
  @override
  Widget build(BuildContext context) {
    final deltaText = delta == null ? 'MONTH TO DATE' : '${delta! >= 0 ? '+' : ''}${delta!.toStringAsFixed(1)}%';
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
      decoration: BoxDecoration(color: const Color(0xFF12271E), borderRadius: BorderRadius.circular(27), border: Border.all(color: const Color(0xFF1B4A35))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(label, style: const TextStyle(color: muted, fontSize: 14, letterSpacing: 0))),
          Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7), decoration: BoxDecoration(color: const Color(0xFF1B4934), borderRadius: BorderRadius.circular(30)), child: Text(deltaText, style: const TextStyle(color: emerald, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0))),
        ]),
        const SizedBox(height: 10),
        loading ? const SizedBox(height: 58, child: Align(alignment: Alignment.centerLeft, child: SizedBox(width: 110, child: LinearProgressIndicator()))) : AnimatedNumberText(value: value.toDouble(), style: GoogleFonts.spaceGrotesk(fontSize: 48, fontWeight: FontWeight.w700, color: const Color(0xFFE8F0EC), letterSpacing: 0, fontFeatures: const [FontFeature.tabularFigures()])),
        const SizedBox(height: 12),
        SizedBox(height: 62, width: double.infinity, child: CustomPaint(painter: SparklinePainter(values: sparkline))),
      ]),
    );
  }
}

class SparklinePainter extends CustomPainter {
  const SparklinePainter({required this.values});
  final List<double> values;
  @override
  void paint(Canvas canvas, Size size) {
    final points = values.isEmpty ? List<double>.filled(7, 0) : values.length == 1 ? List<double>.filled(7, values.first) : values;
    final minValue = points.reduce((a, b) => a < b ? a : b);
    final maxValue = points.reduce((a, b) => a > b ? a : b);
    final range = (maxValue - minValue).abs() < 0.001 ? 1.0 : maxValue - minValue;
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final x = points.length == 1 ? size.width : size.width * i / (points.length - 1);
      final y = size.height - 7 - ((points[i] - minValue) / range) * (size.height - 18);
      if (i == 0) { path.moveTo(x, y); } else { path.lineTo(x, y); }
    }
    canvas.drawPath(path, Paint()..color = emerald..strokeWidth = 3..style = PaintingStyle.stroke..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
  }
  @override
  bool shouldRepaint(covariant SparklinePainter oldDelegate) => oldDelegate.values != values;
}

class AnimatedNumberText extends StatelessWidget {
  const AnimatedNumberText({super.key, required this.value, required this.style});
  final double value; final TextStyle style;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween<double>(begin: 0, end: value), duration: const Duration(milliseconds: 950), curve: Curves.easeOutCubic,
    builder: (context, current, _) => Text(NumberFormat('#,##0.##').format(current), style: style.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
  );
}

// ignore: unused_element
class _RecentActivityTile extends StatelessWidget {
  const _RecentActivityTile({required this.event});
  final Map<String, Object?> event;
  @override
  Widget build(BuildContext context) {
    final isDp = event['kind'] == 'DP';
    final amount = (event['amount'] as num?)?.toDouble() ?? 0;
    final date = event['date'] as String? ?? '';
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
      leading: CircleAvatar(backgroundColor: const Color(0xFF172820), child: Text(_initials(event['name'] as String? ?? 'User'), style: const TextStyle(color: emerald, fontWeight: FontWeight.w700))),
      title: Text(event['name'] as String? ?? 'User', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
      subtitle: Text('${isDp ? 'DP recorded' : 'Bonus added'} · $date', style: const TextStyle(color: muted, fontSize: 11)),
      trailing: Text('+${NumberFormat('#,##0.##').format(amount)}', style: TextStyle(color: isDp ? emerald : amber, fontWeight: FontWeight.w800, fontSize: 15)),
    );
  }
}

// ignore: unused_element
class _DashboardAlertTile extends StatelessWidget {
  const _DashboardAlertTile({required this.title, required this.value, required this.subtitle, required this.icon, required this.color, required this.onTap});
  final String title, value, subtitle; final IconData icon; final Color color; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(22), child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Icon(icon, color: color, size: 19), const SizedBox(height: 9),
    Text(value, style: GoogleFonts.spaceGrotesk(fontSize: 24, fontWeight: FontWeight.w700, color: color, fontFeatures: const [FontFeature.tabularFigures()])),
    Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
    Text(subtitle, style: const TextStyle(fontSize: 10, color: muted)),
  ]))));
}

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  return parts.take(2).map((part) => part[0].toUpperCase()).join();
}
String dpLevel(double amount, {required bool monthly, UserLevelConfig config = UserLevelConfig.defaults}) =>
    config.labelFor(amount, monthly: monthly);

class UsersPage extends StatefulWidget {
  const UsersPage({super.key, required this.onChanged});
  final VoidCallback onChanged;
  @override State<UsersPage> createState() => _UsersPageState();
}
class _UsersPageState extends State<UsersPage> {
  final search = TextEditingController();
  late final Timer _relativeClock;
  String lifetimeFilter = 'All';
  String monthlyFilter = 'All';
  late Future<List<Object?>> future;
  @override void initState() { super.initState(); load(); search.addListener(load); _relativeClock = Timer.periodic(const Duration(seconds: 30), (_) { if (mounted) setState(() {}); }); }
  void load() => setState(() => future = Future.wait<Object?>([
    AppDatabase.instance.getUsers(search: search.text),
    AppDatabase.instance.getUserLevelConfig(),
  ]));
  @override void dispose() { _relativeClock.cancel(); search.removeListener(load); search.dispose(); super.dispose(); }
  Future<void> edit(Map<String, Object?>? user) async {
    final ok = await showDialog<bool>(context: context, builder: (_) => UserFormDialog(user: user));
    if (ok == true) { load(); widget.onChanged(); }
  }
  Future<void> archive(Map<String, Object?> user) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Archive user?'),
      content: Text('Archive ${user['name']}? Their profile will be hidden from this list.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Archive'))],
    ));
    if (ok == true) { await AppDatabase.instance.archiveUser(user['id'] as int); load(); widget.onChanged(); }
  }
  Widget filterRow(String label, String selected, ValueChanged<String> onSelected, List<String> levelLabels) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(children: [
      SizedBox(width: 66, child: Text(label, style: const TextStyle(fontSize: 10, color: muted, fontWeight: FontWeight.w800))),
      Expanded(child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
        for (final item in ['All', ...levelLabels])
          Padding(padding: const EdgeInsets.only(right: 7), child: ChoiceChip(
            label: Text(item), selected: selected == item, onSelected: (_) => onSelected(item), showCheckmark: false,
            selectedColor: emerald, labelStyle: TextStyle(color: selected == item ? bg : muted, fontWeight: selected == item ? FontWeight.w800 : FontWeight.w500),
            side: BorderSide(color: selected == item ? emerald : panelBorder),
          )),
      ]))),
    ]),
  );
  @override Widget build(BuildContext context) => FutureBuilder<List<Object?>>(
    future: future,
    builder: (context, snap) {
      final config = snap.data?[1] as UserLevelConfig? ?? UserLevelConfig.defaults;
      final allRows = (snap.data?[0] as List<Map<String, Object?>>?) ?? const [];
      final levelLabels = config.tiers.reversed.map((tier) => tier.label).toList();
      final rows = allRows.where((user) {
        final lifetime = dpLevel((user['lifetime_dp'] as num).toDouble(), monthly: false, config: config);
        final monthly = dpLevel((user['monthly_dp'] as num).toDouble(), monthly: true, config: config);
        return (lifetimeFilter == 'All' || lifetime == lifetimeFilter) &&
            (monthlyFilter == 'All' || monthly == monthlyFilter);
      }).toList();
      return Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 8), child: TextField(
          controller: search,
          decoration: const InputDecoration(hintText: 'Search by name or phone', prefixIcon: Icon(Icons.search_rounded)),
        )),
        Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 10), child: Column(children: [
          filterRow('LIFETIME', lifetimeFilter, (v) => setState(() => lifetimeFilter = v), levelLabels),
          filterRow('MONTHLY', monthlyFilter, (v) => setState(() => monthlyFilter = v), levelLabels),
        ])),
        Expanded(child: snap.connectionState == ConnectionState.waiting
            ? const Center(child: CircularProgressIndicator())
            : rows.isEmpty
                ? EmptyState(
                    title: search.text.isEmpty ? 'No users yet' : 'No matching users',
                    subtitle: search.text.isEmpty ? 'Add your first profile to start building your user list.' : 'Try another name or phone number.',
                    icon: Icons.group_add_rounded,
                    action: search.text.isEmpty ? () => edit(null) : null,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 34),
                    itemCount: rows.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final user = rows[i];
                      final name = user['name'] as String;
                      final lifetimeIndex = config.indexFor((user['lifetime_dp'] as num).toDouble(), monthly: false);
                      final monthlyIndex = config.indexFor((user['monthly_dp'] as num).toDouble(), monthly: true);
                      final lifetime = config.tiers[lifetimeIndex].label;
                      final monthly = config.tiers[monthlyIndex].label;
                      return Card(child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                        leading: CircleAvatar(radius: 23, backgroundColor: const Color(0xFF172820), child: Text(_initials(name), style: const TextStyle(color: emerald, fontWeight: FontWeight.w800))),
                        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            Flexible(child: Text(_maskPhone(user['phone'] as String), style: const TextStyle(color: muted, fontSize: 12))),
                            IconButton(
                              tooltip: 'Copy phone number',
                              visualDensity: VisualDensity.compact,
                              constraints: const BoxConstraints.tightFor(width: 32, height: 30),
                              padding: EdgeInsets.zero,
                              onPressed: () => _copyPhone(context, user['phone'] as String),
                              icon: const Icon(Icons.copy_rounded, size: 15, color: emerald),
                            ),
                          ]),
                          const SizedBox(height: 2),
                          Text(user['latest_dp_at'] == null ? 'No DP history' : 'DP ${_timeSinceDp(user['latest_dp_at'] as String)}', style: TextStyle(color: user['latest_dp_at'] == null ? muted : emerald, fontSize: 11, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 2),
                          Text(user['latest_contact_at'] == null ? 'Never contacted' : 'Contact ${_timeSinceContact(user['latest_contact_at'] as String)}', style: TextStyle(color: user['latest_contact_at'] == null ? muted : const Color(0xFF72A8FF), fontSize: 11, fontWeight: FontWeight.w600)),
                        ]),
                        trailing: SizedBox(width: 125, child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Text('L${lifetimeIndex + 1} · $lifetime', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: lifetimeIndex == 3 ? amber : emerald, fontWeight: FontWeight.w800, fontSize: 11)),
                          Text('M${monthlyIndex + 1} · $monthly', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: muted, fontSize: 10)),
                        ])),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => UserProfilePage(userId: user['id'] as int, onChanged: () { load(); widget.onChanged(); }))),
                        onLongPress: () => archive(user),
                      ));
                    },
                  )),
      ]);
    },
  );
}

String _timeSinceDp(String value) {
  final parsed = DateTime.tryParse(value)?.toLocal();
  if (parsed == null) return 'time unavailable';
  final elapsed = DateTime.now().difference(parsed);
  if (elapsed.isNegative) return 'just now';
  if (elapsed.inDays >= 1) return '${elapsed.inDays} ${elapsed.inDays == 1 ? 'day' : 'days'} ago';
  if (elapsed.inHours >= 1) return '${elapsed.inHours} ${elapsed.inHours == 1 ? 'hour' : 'hours'} ago';
  if (elapsed.inMinutes >= 1) return '${elapsed.inMinutes} ${elapsed.inMinutes == 1 ? 'minute' : 'minutes'} ago';
  return 'just now';
}

String _timeSinceContact(String value) {
  final parsed = DateTime.tryParse(value)?.toLocal();
  if (parsed == null) return 'time unavailable';
  final elapsed = DateTime.now().difference(parsed);
  if (elapsed.isNegative || elapsed.inSeconds < 60) return 'just now';
  if (elapsed.inDays >= 1) return '${elapsed.inDays}d ago';
  if (elapsed.inHours >= 1) return '${elapsed.inHours}h ago';
  return '${elapsed.inMinutes}m ago';
}

Future<void> _copyPhone(BuildContext context, String phone) async {
  await Clipboard.setData(ClipboardData(text: phone));
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Phone number copied.')),
    );
  }
}

String _maskPhone(String phone) {
  if (phone.length < 7) return phone;
  return '${phone.substring(0, 2)}••• ••${phone.substring(phone.length - 3)}';
}
class UserProfilePage extends StatefulWidget {
  const UserProfilePage({super.key, required this.userId, required this.onChanged});
  final int userId;
  final VoidCallback onChanged;
  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage> {
  late Future<List<Object?>> data;
  @override
  void initState() { super.initState(); load(); }
  void load() {
    data = Future.wait<Object?>([
      AppDatabase.instance.getUserProfile(widget.userId),
      AppDatabase.instance.getUserTimeline(widget.userId),
      AppDatabase.instance.getUserDpInsights(widget.userId),
      AppDatabase.instance.getUserLevelConfig(),
      AppDatabase.instance.getContactReminders(userId: widget.userId),
      AppDatabase.instance.getUserDpCalendar(widget.userId, days: 30),
    ]);
  }
  Future<void> edit(Map<String, Object?> user) async {
    final saved = await showDialog<bool>(context: context, builder: (_) => UserFormDialog(user: user));
    if (saved == true && mounted) { setState(load); widget.onChanged(); }
  }
  Future<void> recordContact(Map<String, Object?> user) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => ContactLogDialog(users: [user], initialUserId: widget.userId),
    );
    if (saved == true && mounted) { setState(load); widget.onChanged(); }
  }
  Future<void> setContactReminder(Map<String, Object?> user) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => ContactReminderDialog(userId: widget.userId, userName: user['name'] as String? ?? 'User'),
    );
    if (saved == true && mounted) { setState(load); widget.onChanged(); }
  }
  Future<void> completeReminder(int id) async {
    await AppDatabase.instance.completeContactReminder(id);
    await MatchNotificationService.cancelContactReminder(id);
    if (mounted) { setState(load); widget.onChanged(); }
  }
  Future<void> cancelReminder(int id) async {
    await AppDatabase.instance.deleteContactReminder(id);
    await MatchNotificationService.cancelContactReminder(id);
    if (mounted) { setState(load); widget.onChanged(); }
  }
  Future<void> quickEntry(String type) async {
    final saved = await QuickEntrySheet.show(context, initialUserId: widget.userId, initialType: type);
    if (!mounted || saved == null) return;
    setState(load);
    widget.onChanged();
    showQuickEntryUndo(context, saved, () {
      if (mounted) setState(load);
      widget.onChanged();
    });
  }

  String amount(Object? value) {
    final n = (value as num?)?.toDouble() ?? 0;
    return n.toStringAsFixed(n % 1 == 0 ? 0 : 2);
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('User profile')),
    body: FutureBuilder<List<Object?>>(
      future: data,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snap.hasError || snap.data == null || snap.data![0] == null) {
          return const EmptyState(title: 'Profile unavailable', subtitle: 'This user profile could not be loaded.');
        }
        final user = snap.data![0] as Map<String, Object?>;
        final timeline = snap.data![1] as List<Map<String, Object?>>;
        final insights = snap.data![2] as Map<String, Object?>;
        final levelConfig = snap.data![3] as UserLevelConfig? ?? UserLevelConfig.defaults;
        final reminders = snap.data![4] as List<Map<String, Object?>>? ?? const [];
        final dpCalendar = snap.data![5] as List<Map<String, Object?>>? ?? const [];
        final lifetimeLevel = levelConfig.labelFor((user['lifetime_dp'] as num? ?? 0).toDouble(), monthly: false);
        final monthlyLevel = levelConfig.labelFor((user['monthly_dp'] as num? ?? 0).toDouble(), monthly: true);
        final name = user['name'] as String? ?? 'User';
        final lastDp = user['last_dp_date'] as String?;
        final daysSinceLastDp = user['days_since_last_dp'] as int?;
        final lastContact = user['last_contact_date'] as String?;
        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
          children: [
            Card(child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  CircleAvatar(radius: 27, backgroundColor: const Color(0xFFFFE6D9), child: Text(name.isEmpty ? '?' : name[0].toUpperCase(), style: const TextStyle(color: emerald, fontSize: 20, fontWeight: FontWeight.w800))),
                  const SizedBox(width: 13),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    Text(user['phone'] as String? ?? '', style: const TextStyle(color: muted)),
                  ])),
                  IconButton(onPressed: () => edit(user), icon: const Icon(Icons.edit_outlined)),
                ]),
                if ((user['notes'] as String? ?? '').isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(user['notes'] as String, style: const TextStyle(color: muted)),
                ],
                const SizedBox(height: 14),
                Text('Added: ${(user['created_at'] as String? ?? '').split('T').first}', style: const TextStyle(color: muted, fontSize: 12)),
                Text('Last DP: ${lastDp == null ? 'Never' : daysSinceLastDp == 0 ? 'Today' : daysSinceLastDp == 1 ? 'Yesterday' : '$daysSinceLastDp days ago · $lastDp'}', style: const TextStyle(color: muted, fontSize: 12)),
                Text('Last contact: ${lastContact ?? 'Not recorded'}', style: const TextStyle(color: muted, fontSize: 12)),
                if ((user['preferred_language'] as String? ?? '').isNotEmpty)
                  Text('Preferred language: ${user['preferred_language']}', style: const TextStyle(color: muted, fontSize: 12)),
                if ((user['preferred_contact_method'] as String? ?? '').isNotEmpty)
                  Text('Preferred contact: ${user['preferred_contact_method']}', style: const TextStyle(color: muted, fontSize: 12)),
              ]),
            )),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: FilledButton.icon(
                onPressed: () => recordContact(user),
                icon: const Icon(Icons.add_comment_outlined),
                label: const Text('Record Contact'),
              )),
              const SizedBox(width: 10),
              Expanded(child: OutlinedButton.icon(
                onPressed: () => setContactReminder(user),
                icon: const Icon(Icons.notifications_active_outlined),
                label: const Text('Set Reminder'),
              )),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: OutlinedButton.icon(
                onPressed: () => quickEntry('DP'),
                icon: const Icon(Icons.account_balance_wallet_outlined),
                label: const Text('Quick DP'),
              )),
              const SizedBox(width: 10),
              Expanded(child: FilledButton.icon(
                onPressed: () => quickEntry('Bonus'),
                icon: const Icon(Icons.card_giftcard_outlined),
                label: const Text('Quick Bonus'),
              )),
            ]),
            if (reminders.isNotEmpty) ...[
              const SizedBox(height: 14),
              const SectionHeading('Contact reminders', trailing: 'Repeats daily'),
              const SizedBox(height: 8),
              ...reminders.map((reminder) {
                final when = DateTime.tryParse(reminder['remind_at'] as String? ?? '');
                final reminderId = reminder['id'] as int;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const CircleAvatar(backgroundColor: Color(0xFF3A3020), child: Icon(Icons.notifications_active_outlined, color: amber)),
                    title: Text(when == null ? 'Scheduled reminder' : DateFormat('EEE, d MMM · h:mm a').format(when.toLocal())),
                    subtitle: Text('${(reminder['reason'] as String? ?? '').isEmpty ? 'Contact this user' : reminder['reason']}\nRepeats daily until completed'),
                    isThreeLine: true,
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                        tooltip: 'Mark reminder completed',
                        onPressed: () => completeReminder(reminderId),
                        icon: const Icon(Icons.check_circle_outline_rounded, color: emerald),
                      ),
                      IconButton(
                        tooltip: 'Cancel reminder',
                        onPressed: () => cancelReminder(reminderId),
                        icon: const Icon(Icons.close_rounded, color: muted),
                      ),
                    ]),
                  ),
                );
              }),
            ],
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: MetricCard(label: 'Lifetime DP', value: amount(user['lifetime_dp']), icon: Icons.account_balance_wallet_rounded)),
              const SizedBox(width: 10),
              Expanded(child: MetricCard(label: 'Lifetime bonus', value: amount(user['lifetime_bonus']), icon: Icons.card_giftcard_rounded)),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: MetricCard(label: 'DP records', value: '${user['dp_transactions']}', icon: Icons.receipt_long_rounded)),
              const SizedBox(width: 10),
              Expanded(child: MetricCard(label: 'Bonus records', value: '${user['bonus_transactions']}', icon: Icons.redeem_rounded)),
            ]),
            const SizedBox(height: 12),
            Card(child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('LIFETIME LEVEL', style: TextStyle(color: muted, fontSize: 10, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  Text(lifetimeLevel, style: const TextStyle(color: emerald, fontWeight: FontWeight.w800, fontSize: 15)),
                ])),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('MONTHLY LEVEL', style: TextStyle(color: muted, fontSize: 10, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  Text(monthlyLevel, style: const TextStyle(color: emerald, fontWeight: FontWeight.w800, fontSize: 15)),
                ])),
              ]),
            )),
            const SizedBox(height: 20),
            const SectionHeading('DP behaviour · Last 30 days', trailing: 'Recent pattern'),
            if ((insights['usual_time_records'] as int? ?? 0) >= 3 &&
                insights['usual_minute'] is num)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Usual DP entry time: ${TimeOfDay(hour: (insights['usual_minute'] as num).round() ~/ 60, minute: (insights['usual_minute'] as num).round() % 60).format(context)} · based on ${insights['usual_time_records']} records',
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
              ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: MetricCard(label: 'DP total · 30 days', value: amount(insights['total']), icon: Icons.account_balance_wallet_rounded)),
              const SizedBox(width: 10),
              Expanded(child: MetricCard(label: 'Active DP days', value: '${insights['active_days']}', icon: Icons.calendar_today_rounded)),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: MetricCard(label: 'Average per DP day', value: amount(insights['average_per_day']), icon: Icons.trending_up_rounded)),
              const SizedBox(width: 10),
              Expanded(child: MetricCard(label: 'Highest DP day', value: amount(insights['highest_day']), icon: Icons.emoji_events_outlined)),
            ]),
            const SizedBox(height: 8),
            Text(
              insights['average_gap'] == null
                  ? 'Average gap between DP days: Not enough activity yet'
                  : 'Average gap between DP days: ${(insights['average_gap'] as num).toStringAsFixed(1)} days',
              style: const TextStyle(color: muted, fontSize: 12),
            ),
            const SizedBox(height: 20),
            const SectionHeading('DP activity · Last 30 days', trailing: 'Daily activity'),
            const SizedBox(height: 10),
            Builder(builder: (context) {
              final daily = <String, double>{
                for (final row in dpCalendar)
                  row['entry_date'] as String: (row['day_total'] as num).toDouble(),
              };
              final peak = daily.values.fold<double>(0, (best, value) => value > best ? value : best);
              return Card(child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${daily.length} active DP days in the last 30 days', style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 7,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 5,
                    crossAxisSpacing: 5,
                    children: List.generate(30, (index) {
                      final day = DateTime.now().subtract(Duration(days: 29 - index));
                      final key = day.toIso8601String().substring(0, 10);
                      final total = daily[key] ?? 0;
                      final intensity = peak <= 0 ? 0.0 : (total / peak).clamp(0.0, 1.0).toDouble();
                      final fill = total <= 0 ? const Color(0xFFF0F1F4) : Color.lerp(const Color(0xFFFFE6D9), emerald, intensity)!;
                      return Tooltip(
                        message: '${DateFormat('MMM d').format(day)} · ${amount(total)} coins',
                        child: Container(
                          decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(6)),
                          alignment: Alignment.center,
                          child: Text('${day.day}', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: total > 0 && intensity > .55 ? Colors.white : const Color(0xFF58616E))),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 8),
                  const Text('Darker days indicate higher DP activity.', style: TextStyle(color: muted, fontSize: 11)),
                ]),
              ));
            }),
            const SizedBox(height: 20),
            const SectionHeading('Activity timeline', trailing: 'Newest first'),
            const SizedBox(height: 10),
            if (timeline.isEmpty)
              const EmptyState(title: 'No activity recorded', subtitle: 'DP, bonus, contact and issue history will appear here.')
            else
              ...timeline.map((event) {
                final kind = event['kind'] as String? ?? 'Activity';
                final date = event['event_date'] as String? ?? '';
                final detail = event['detail'] as String? ?? '';
                final icon = kind == 'DP' ? Icons.account_balance_wallet_outlined : kind == 'Bonus' ? Icons.card_giftcard_outlined : kind == 'Contact' ? Icons.chat_bubble_outline : Icons.support_agent_outlined;
                final value = event['amount'];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(backgroundColor: const Color(0xFF183B36), child: Icon(icon, color: emerald)),
                    title: Text(kind, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('$date · $detail'),
                    trailing: value == null ? null : Text(amount(value), style: const TextStyle(color: emerald, fontWeight: FontWeight.w800)),
                  ),
                );
              }),
          ],
        );
      },
    ),
  );
}

class UserFormDialog extends StatefulWidget {
  const UserFormDialog({super.key, this.user});
  final Map<String, Object?>? user;
  @override
  State<UserFormDialog> createState() => _UserFormDialogState();
}
class _UserFormDialogState extends State<UserFormDialog> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.user?['name'] as String? ?? '');
  late final phone = TextEditingController(text: widget.user?['phone'] as String? ?? '');
  late final notes = TextEditingController(text: widget.user?['notes'] as String? ?? '');
  late final preferredLanguage = TextEditingController(text: widget.user?['preferred_language'] as String? ?? '');
  late final preferredContactMethod = TextEditingController(text: widget.user?['preferred_contact_method'] as String? ?? '');
  bool saving = false;
  bool hasPreviousDp = false;
  DateTime? previousDpAt;
  late bool doNotContact = (widget.user?['do_not_contact'] as int? ?? 0) == 1;
  @override
  void dispose() { name.dispose(); phone.dispose(); notes.dispose(); preferredLanguage.dispose(); preferredContactMethod.dispose(); super.dispose(); }
  Future<void> choosePreviousDpAt() async {
    final now = DateTime.now();
    final initial = previousDpAt ?? now;
    final date = await AppDatePicker.show(context: context, initialDate: initial, firstDate: DateTime(2000), lastDate: now);
    if (date == null || !mounted) return;
    final time = await AppTimePicker.show(context: context, initialTime: TimeOfDay.fromDateTime(initial));
    if (time == null || !mounted) return;
    final chosen = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    if (chosen.isAfter(now)) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Previous DP time cannot be in the future.'))); return; }
    setState(() => previousDpAt = chosen);
  }
  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    if (widget.user == null && hasPreviousDp && previousDpAt == null) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Choose the previous DP date and time.'))); return; }
    setState(() => saving = true);
    try {
      if (widget.user == null) {
        await AppDatabase.instance.addUser(name: name.text, phone: phone.text, notes: notes.text, doNotContact: doNotContact, preferredLanguage: preferredLanguage.text, preferredContactMethod: preferredContactMethod.text, hasPreviousDp: hasPreviousDp, previousDpAt: hasPreviousDp ? previousDpAt : null);
      } else {
        await AppDatabase.instance.updateUser(id: widget.user!['id'] as int, name: name.text, phone: phone.text, notes: notes.text, doNotContact: doNotContact, preferredLanguage: preferredLanguage.text, preferredContactMethod: preferredContactMethod.text);
        unawaited(MatchNotificationService.rescheduleAllUpcoming().catchError((_) {}));
      }
      if (mounted) Navigator.pop(context, true);
    } on DuplicatePhoneException catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } on DatabaseException catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
        e.isUniqueConstraintError() ? 'That phone number is already registered.' : 'Could not save this profile.',
      )));
    }
  }
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.user == null ? 'Add user' : 'Edit user'),
    content: Form(key: form, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextFormField(controller: name, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Full name'), validator: (v) => v == null || v.trim().isEmpty ? 'Enter a name' : null),
      const SizedBox(height: 12),
      TextFormField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone number'), validator: (v) => v == null || v.trim().length < 5 ? 'Enter a valid phone number' : null),
      if (widget.user == null) ...[
        const SizedBox(height: 12),
        SwitchListTile(contentPadding: EdgeInsets.zero, value: hasPreviousDp, onChanged: saving ? null : (value) => setState(() { hasPreviousDp = value; if (!value) previousDpAt = null; }), title: const Text('Has deposited before?'), subtitle: const Text('Record the date and time of their previous DP.')),
        if (hasPreviousDp) ...[
          Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: saving ? null : choosePreviousDpAt, icon: const Icon(Icons.schedule_rounded), label: Text(previousDpAt == null ? 'Choose previous DP date & time' : DateFormat('dd MMM yyyy · hh:mm a').format(previousDpAt!)))),
          if (previousDpAt == null) const Align(alignment: Alignment.centerLeft, child: Text('Please select when the previous DP happened.', style: TextStyle(color: amber, fontSize: 12))),
        ],
      ],
      const SizedBox(height: 12),
      TextFormField(controller: preferredLanguage, decoration: const InputDecoration(labelText: 'Preferred language (optional)', hintText: 'e.g. Bangla, English')),
      const SizedBox(height: 12),
      TextFormField(controller: preferredContactMethod, decoration: const InputDecoration(labelText: 'Preferred contact method (optional)', hintText: 'e.g. WhatsApp, Phone call, SMS, IMO')),
      const SizedBox(height: 12),
      TextFormField(controller: notes, maxLines: 3, decoration: const InputDecoration(labelText: 'Notes (optional)')),
      const SizedBox(height: 8),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: doNotContact,
        onChanged: saving ? null : (value) => setState(() => doNotContact = value),
        title: const Text('Do not contact'),
        subtitle: const Text('Exclude this user from match reminders and contact prompts.'),
      ),
    ]))),
    actions: [
      TextButton(onPressed: saving ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
      FilledButton(onPressed: saving ? null : save, child: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Save user')),
    ],
  );
}


class ActivityPage extends StatefulWidget {
  const ActivityPage({super.key});
  @override
  State<ActivityPage> createState() => _ActivityPageState();
}
class _ActivityPageState extends State<ActivityPage> {
  String section = 'dp';
  late Future<List<Map<String, Object?>>> dpEntries;
  late Future<List<Map<String, Object?>>> bonusEntries;
  @override
  void initState() {
    super.initState();
    load();
  }
  void load() {
    dpEntries = AppDatabase.instance.getDpEntries();
    bonusEntries = AppDatabase.instance.getBonusEntries();
  }
  Future<void> addRecord() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => section == 'dp' ? const DpEntryDialog() : const BonusEntryDialog(),
    );
    if (!mounted) return;
    if (saved == true) setState(load);
  }

  Future<void> editRecord(Map<String, Object?> row, bool isDp) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => isDp ? DpEntryDialog(existing: row) : BonusEntryDialog(existing: row),
    );
    if (mounted && saved == true) setState(load);
  }

  Future<void> deleteRecord(Map<String, Object?> row, bool isDp) async {
    final label = isDp ? 'DP record' : 'bonus record';
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: Text('Delete $label?'),
      content: const Text('This record will be removed from totals and history. A deletion entry will be kept in the audit log.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
      ],
    ));
    if (confirmed != true) return;
    if (isDp) {
      await AppDatabase.instance.deleteDpEntry(row['id'] as int);
    } else {
      await AppDatabase.instance.deleteBonusEntry(row['id'] as int);
    }
    if (mounted) setState(load);
  }
  @override
  Widget build(BuildContext context) {
    final isDp = section == 'dp';
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Row(children: [
          Expanded(child: Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(20), border: Border.all(color: panelBorder)),
            child: Row(children: [
              _ActivitySegment(label: 'DP', selected: section == 'dp', onTap: () => setState(() => section = 'dp')),
              _ActivitySegment(label: 'Bonuses', selected: section == 'bonus', onTap: () => setState(() => section = 'bonus')),
            ]),
          )),
          const SizedBox(width: 10),
          FilledButton.icon(onPressed: addRecord, icon: const Icon(Icons.add, size: 18), label: Text(isDp ? 'Record' : 'Add bonus')),
        ]),
      ),
      Expanded(child: FutureBuilder<List<Map<String, Object?>>>(
        future: isDp ? dpEntries : bonusEntries,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          final rows = snap.data ?? [];
          if (rows.isEmpty) {
            return EmptyState(
              title: isDp ? 'No DP records yet' : 'No bonus records yet',
              subtitle: isDp ? 'Record your first DP entry to start building your activity history.' : 'Add your first bonus record to keep its history separate from DP.',
              icon: isDp ? Icons.account_balance_wallet_rounded : Icons.card_giftcard_rounded,
              action: addRecord,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            itemCount: rows.length,
            separatorBuilder: (_, __) => const SizedBox(height: 9),
            itemBuilder: (context, i) {
              final row = rows[i];
              final amount = (row[isDp ? 'total' : 'amount'] as num).toDouble();
              final date = row['entry_date'] as String;
              return Card(child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFF183B36),
                  child: Icon(isDp ? Icons.account_balance_wallet_outlined : Icons.card_giftcard_rounded, color: emerald),
                ),
                title: Text(row['user_name'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  isDp ? '$date  •  ${row['dp_count']} DP' : '$date  •  ${row['reason']}',
                  style: const TextStyle(color: muted),
                ),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(
                    amount.toStringAsFixed(amount % 1 == 0 ? 0 : 2),
                    style: TextStyle(color: isDp ? emerald : const Color(0xFFFFC36B), fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') editRecord(row, isDp);
                      if (value == 'delete') deleteRecord(row, isDp);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit record')),
                      PopupMenuItem(value: 'delete', child: Text('Delete record')),
                    ],
                  ),
                ]),
              ));
            },
          );
        },
      )),
    ]);
  }
}

class _ActivitySegment extends StatelessWidget {
  const _ActivitySegment({required this.label, required this.selected, required this.onTap});
  final String label; final bool selected; final VoidCallback onTap;
  @override Widget build(BuildContext context) => Expanded(child: InkWell(
    onTap: onTap, borderRadius: BorderRadius.circular(15),
    child: AnimatedContainer(duration: const Duration(milliseconds: 180), padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: BoxDecoration(color: selected ? const Color(0xFFFFE6D9) : Colors.transparent, borderRadius: BorderRadius.circular(15)),
      child: Center(child: Text(label, style: TextStyle(color: selected ? emerald : muted, fontWeight: FontWeight.w700))),
    ),
  ));
}
class BonusEntryDialog extends StatefulWidget {
  const BonusEntryDialog({super.key, this.existing, this.initialUserId});
  final Map<String, Object?>? existing;
  final int? initialUserId;
  @override
  State<BonusEntryDialog> createState() => _BonusEntryDialogState();
}

class _BonusEntryDialogState extends State<BonusEntryDialog> {
  final form = GlobalKey<FormState>();
  final amount = TextEditingController();
  final relatedDp = TextEditingController();
  final notes = TextEditingController();
  final searchController = TextEditingController();
  int? userId;
  int? participantId;
  String ownerType = 'User';
  String search = '';
  String reason = 'Deposit';
  bool saving = false;
  late Future<List<Object?>> recipients;

  @override
  void initState() {
    super.initState();
    userId = widget.initialUserId;
    final row = widget.existing;
    if (row != null) {
      userId = row['user_id'] as int;
      amount.text = (row['amount'] as num).toString();
      reason = row['reason'] as String? ?? 'Other';
      relatedDp.text = row['related_dp'] == null ? '' : (row['related_dp'] as num).toString();
      notes.text = row['notes'] as String? ?? '';
    }
    recipients = Future.wait<Object?>([
      AppDatabase.instance.getUsers(includeArchivedId: userId),
      QuizDatabase.instance.getParticipants(),
    ]);
  }

  @override
  void dispose() {
    amount.dispose();
    relatedDp.dispose();
    notes.dispose();
    searchController.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    if (ownerType == 'User' && userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Select a user first.')));
      return;
    }
    if (ownerType == 'Quiz participant' && participantId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Select a quiz participant first.')));
      return;
    }
    setState(() => saving = true);
    try {
      final existing = widget.existing;
      final value = double.parse(amount.text.trim());
      final dp = relatedDp.text.trim().isEmpty ? null : double.parse(relatedDp.text.trim());
      if (existing == null && ownerType == 'Quiz participant') {
        await QuizDatabase.instance.addQuizBonus(
          participantId: participantId!,
          date: DateTime.now(),
          amount: value,
          reason: reason,
          relatedDp: dp,
          notes: notes.text,
        );
      } else if (existing == null) {
        await AppDatabase.instance.addBonusEntry(
          userId: userId!,
          date: DateTime.now(),
          amount: value,
          reason: reason,
          relatedDp: dp,
          notes: notes.text,
        );
      } else {
        await AppDatabase.instance.updateBonusEntry(
          id: existing['id'] as int,
          userId: userId!,
          amount: value,
          reason: reason,
          relatedDp: dp,
          notes: notes.text,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } on Exception {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save this bonus record.')));
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.existing == null ? 'Add bonus record' : 'Edit bonus record'),
    content: SizedBox(width: 420, child: FutureBuilder<List<Object?>>(
      future: recipients,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const SizedBox(height: 110, child: Center(child: CircularProgressIndicator()));
        }
        if (snap.hasError) {
          return const Text('Could not load recipients. Close this form and try again.');
        }
        final users = snap.data?[0] as List<Map<String, Object?>>? ?? const [];
        final participants = snap.data?[1] as List<Map<String, Object?>>? ?? const [];
        final filteredUsers = users.where((u) =>
          '${u['name']} ${u['phone']}'.toLowerCase().contains(search.toLowerCase())).toList();
        final filteredParticipants = participants.where((p) =>
          '${p['name']} ${p['phone']}'.toLowerCase().contains(search.toLowerCase())).toList();

        if (userId == null && users.isNotEmpty) userId = users.first['id'] as int;
        if (participantId == null && participants.isNotEmpty) participantId = participants.first['id'] as int;

        final isEditing = widget.existing != null;
        final selectedUserExists = filteredUsers.any((u) => u['id'] == userId);
        final selectedParticipantExists = filteredParticipants.any((p) => p['id'] == participantId);

        return Form(key: form, child: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!isEditing) ...[
              const Text('Award bonus to', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: muted)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                ChoiceChip(
                  label: const Text('Users'),
                  selected: ownerType == 'User',
                  onSelected: saving ? null : (_) => setState(() { ownerType = 'User'; search = ''; searchController.clear(); }),
                ),
                ChoiceChip(
                  label: const Text('Quiz Participants'),
                  selected: ownerType == 'Quiz participant',
                  onSelected: saving ? null : (_) => setState(() { ownerType = 'Quiz participant'; search = ''; searchController.clear(); }),
                ),
              ]),
              const SizedBox(height: 10),
            ],
            TextField(
              controller: searchController,
              onChanged: (value) => setState(() => search = value),
              decoration: InputDecoration(
                labelText: ownerType == 'User' ? 'Search user by name or number' : 'Search quiz participant by name or number',
                prefixIcon: const Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 8),
            if (ownerType == 'User') ...[
              if (filteredUsers.isEmpty)
                const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('No matching users. Try another search or switch to Quiz Participants.'))
              else
                AppDropdownField<int>(
                  initialValue: selectedUserExists ? userId : null,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'User'),
                  items: filteredUsers.map((u) => DropdownMenuItem<int>(
                    value: u['id'] as int,
                    child: Text('${u['name']} · ${u['phone']}', overflow: TextOverflow.ellipsis),
                  )).toList(),
                  onChanged: saving ? null : (v) => setState(() => userId = v),
                ),
            ] else ...[
              if (filteredParticipants.isEmpty)
                const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('No matching quiz participants. Add one from Track Quiz first.'))
              else
                AppDropdownField<int>(
                  initialValue: selectedParticipantExists ? participantId : null,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Quiz participant'),
                  items: filteredParticipants.map((p) => DropdownMenuItem<int>(
                    value: p['id'] as int,
                    child: Text('${p['name']} · ${p['phone'] ?? 'No phone'}', overflow: TextOverflow.ellipsis),
                  )).toList(),
                  onChanged: saving ? null : (v) => setState(() => participantId = v),
                ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Bonus amount (coins)'),
              validator: (v) {
                final n = double.tryParse(v?.trim() ?? '');
                return n == null || !n.isFinite || n <= 0 ? 'Enter an amount greater than zero' : null;
              },
            ),
            const SizedBox(height: 12),
            AppDropdownField<String>(
              initialValue: reason,
              decoration: const InputDecoration(labelText: 'Reason'),
              items: const ['Deposit', 'Special', 'Promotional', 'Other'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: saving ? null : (v) => setState(() => reason = v ?? 'Other'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: relatedDp,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Related DP (optional)'),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return null;
                final n = double.tryParse(v.trim());
                return n == null || !n.isFinite || n < 0 ? 'Enter a valid amount' : null;
              },
            ),
            const SizedBox(height: 12),
            TextField(controller: notes, maxLines: 2, decoration: const InputDecoration(labelText: 'Notes (optional)')),
          ],
        )));
      },
    )),
    actions: [
      TextButton(onPressed: saving ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
      FilledButton(
        onPressed: saving ? null : save,
        child: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Text(widget.existing == null ? 'Save bonus' : 'Save changes'),
      ),
    ],
  );
}

class DpEntryDialog extends StatefulWidget {
  const DpEntryDialog({super.key, this.existing});
  final Map<String, Object?>? existing;
  @override
  State<DpEntryDialog> createState() => _DpEntryDialogState();
}
class _DpEntryDialogState extends State<DpEntryDialog> {
  final form = GlobalKey<FormState>();
  final amounts = List.generate(5, (_) => TextEditingController());
  final notes = TextEditingController();
  int? userId;
  String userSearch = '';
  bool contacted = false;
  bool saving = false;
  late Future<List<Map<String, Object?>>> users;
  @override
  void initState() {
    super.initState();
    final row = widget.existing;
    if (row != null) {
      userId = row['user_id'] as int;
      for (var i = 0; i < 5; i++) {
        amounts[i].text = (row['dp${i + 1}'] as num).toString();
      }
      contacted = (row['contacted'] as int? ?? 0) == 1;
      notes.text = row['notes'] as String? ?? '';
    }
    users = AppDatabase.instance.getUsers(includeArchivedId: userId);
  }
  @override
  void dispose() { for (final c in amounts) { c.dispose(); } notes.dispose(); super.dispose(); }
  Future<void> save() async {
    if (!form.currentState!.validate() || userId == null) return;
    final values = amounts.map((c) => double.tryParse(c.text.trim()) ?? 0).toList();
    if (!values.any((v) => v > 0)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter at least one DP amount.')));
      return;
    }
    setState(() => saving = true);
    try {
      final existing = widget.existing;
      if (existing == null) {
        await AppDatabase.instance.addDpEntry(userId: userId!, date: DateTime.now(), amounts: values, contacted: contacted, notes: notes.text);
      } else {
        await AppDatabase.instance.updateDpEntry(id: existing['id'] as int, userId: userId!, amounts: values, contacted: contacted, notes: notes.text);
      }
      if (mounted) Navigator.pop(context, true);
    } on Exception {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save this DP record.')));
    }
  }
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.existing == null ? 'Record daily DP' : 'Edit DP record'),
    content: SizedBox(width: 420, child: FutureBuilder<List<Map<String, Object?>>>(
      future: users,
      builder: (context, snap) {
        final rows = snap.data ?? [];
        if (snap.connectionState == ConnectionState.waiting) return const SizedBox(height: 90, child: Center(child: CircularProgressIndicator()));
        if (rows.isEmpty) return const Text('Add a registered user before recording DP.');
        userId ??= rows.first['id'] as int;
        final filteredUsers = rows.where((u) => '${u['name']} ${u['phone']}'.toLowerCase().contains(userSearch.toLowerCase())).toList();
        if (!filteredUsers.any((u) => u['id'] == userId) && filteredUsers.isNotEmpty) userId = filteredUsers.first['id'] as int;
        return Form(key: form, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(onChanged: (value) => setState(() => userSearch = value), decoration: const InputDecoration(labelText: 'Search user by name or number', prefixIcon: Icon(Icons.search))),
          const SizedBox(height: 8),
          AppDropdownField<int>(
            initialValue: filteredUsers.any((u) => u['id'] == userId) ? userId : null,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'User'),
            items: filteredUsers.map((u) => DropdownMenuItem<int>(value: u['id'] as int, child: Text('${u['name']} · ${u['phone']}', overflow: TextOverflow.ellipsis))).toList(),
            onChanged: saving ? null : (v) => setState(() => userId = v),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < 5; i++) ...[
            TextFormField(
              controller: amounts[i],
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: 'DP ${i + 1} (coins)', hintText: 'Optional'),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return null;
                final n = double.tryParse(v);
                return n == null || n < 0 ? 'Enter a valid non-negative amount' : null;
              },
            ),
            const SizedBox(height: 8),
          ],
          TextField(controller: notes, maxLines: 2, decoration: const InputDecoration(labelText: 'Notes (optional)')),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: contacted,
            onChanged: saving ? null : (v) => setState(() => contacted = v ?? false),
            title: const Text('Contacted today'),
            controlAffinity: ListTileControlAffinity.leading,
          ),
        ])));
      },
    )),
    actions: [
      TextButton(onPressed: saving ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
      FilledButton(onPressed: saving ? null : save, child: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Text(widget.existing == null ? 'Save DP' : 'Save changes')),
    ],
  );
}

class PotentialUsersPage extends StatefulWidget {
  const PotentialUsersPage({super.key});
  @override
  State<PotentialUsersPage> createState() => _PotentialUsersPageState();
}
class _PotentialUsersPageState extends State<PotentialUsersPage> {
  final search = TextEditingController();
  late final Timer _relativeClock;
  late Future<List<Map<String, Object?>>> future;
  String statusFilter = 'All';
  static const statusOptions = ['Not Contacted', 'Contacted', 'Interested', 'Follow-up Required', 'Registered / Waiting for First DP', 'First DP Completed – Awaiting Manual Conversion', 'Not Interested', 'Do Not Contact'];
  @override
  void initState() {
    super.initState();
    load();
    search.addListener(load);
    _relativeClock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }
  void load() => setState(() => future = AppDatabase.instance.getPotentialUsers(search: search.text));
  @override
  void dispose() {
    _relativeClock.cancel();
    search.removeListener(load);
    search.dispose();
    super.dispose();
  }
  Future<void> add() async {
    final ok = await showDialog<bool>(context: context, builder: (_) => const PotentialUserDialog());
    if (ok == true && mounted) load();
  }

  Future<void> edit(Map<String, Object?> row) async {
    final ok = await showDialog<bool>(context: context, builder: (_) => PotentialUserDialog(existing: row));
    if (ok == true && mounted) load();
  }
  Future<void> recordProspectContact(Map<String, Object?> row) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => PotentialContactDialog(potentialUserId: row['id'] as int),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Contact activity saved.')));
      load();
    }
  }

  Future<void> deleteProspect(Map<String, Object?> row) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete new user?'),
        content: Text('Permanently delete ${row['name']} and all contact history recorded for this profile? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD83D4C)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete permanently'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await AppDatabase.instance.deletePotentialUser(row['id'] as int);
      if (!mounted) return;
      load();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('New user and contact history deleted.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not delete this new user: $e')));
    }
  }

  Future<void> viewProspectHistory(Map<String, Object?> row) async {
    await showDialog<void>(
      context: context,
      builder: (_) => PotentialContactHistoryDialog(
        potentialUserId: row['id'] as int,
        customerName: row['name'] as String? ?? 'Potential customer',
      ),
    );
  }

  Future<void> markFirstDp(Map<String, Object?> row) async {
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Confirm first DP'),
      content: Text('Confirm that ${row['name']} has completed their first DP? This makes the profile eligible for manual conversion; it does not automatically create a regular user.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirm first DP'))],
    ));
    if (confirmed != true) return;
    await AppDatabase.instance.markPotentialUserFirstDp(row['id'] as int, completed: true);
    if (mounted) load();
  }

  Future<void> convert(Map<String, Object?> row) async {
    if ((row['first_dp_completed'] as int? ?? 0) != 1) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mark the first DP as completed before converting this user.')));
      return;
    }
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Convert to regular user?'),
      content: Text('Move ${row['name']} into Regular Users? Their original acquisition source will remain in New User Center history.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Convert manually'))],
    ));
    if (confirmed != true) return;
    try {
      await AppDatabase.instance.convertPotentialUser(row['id'] as int);
      if (!mounted) return;
      load();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('New user converted to a regular user.')));
    } on Exception catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().contains('already registered') ? 'This phone number is already registered.' : 'Could not convert this prospect.')));
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: bg,
    body: SafeArea(child: Column(children: [
    Padding(padding: const EdgeInsets.fromLTRB(18, 12, 18, 4), child: Align(alignment: Alignment.centerLeft, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('New User Center', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF18202B))),
      const SizedBox(height: 3),
      const Text('Track where every new user came from and follow them until their first DP.', style: TextStyle(color: muted, fontSize: 12)),
      const Text('Recently contacted users automatically appear first.', style: TextStyle(color: Color(0xFF238653), fontSize: 11, fontWeight: FontWeight.w700)),
    ]))),
    Padding(padding: const EdgeInsets.fromLTRB(18, 10, 18, 10), child: Row(children: [
      Expanded(child: TextField(controller: search, decoration: const InputDecoration(hintText: 'Search new users', prefixIcon: Icon(Icons.search)))),
      const SizedBox(width: 10),
      FilledButton.icon(onPressed: add, icon: const Icon(Icons.add), label: const Text('Add')),
    ])),
    SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        children: ['All', ...statusOptions].map((value) => Padding(
          padding: const EdgeInsets.only(right: 7),
          child: ChoiceChip(
            label: Text(value),
            selected: statusFilter == value,
            onSelected: (_) => setState(() => statusFilter = value),
          ),
        )).toList(),
      ),
    ),
    Expanded(child: FutureBuilder<List<Map<String, Object?>>>(
      future: future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snap.hasError) return const EmptyState(title: 'Could not load prospects', subtitle: 'Please close and reopen this page.');
        final allRows = snap.data ?? [];
        final rows = statusFilter == 'All' ? allRows : allRows.where((row) => row['status'] == statusFilter).toList();
        final waiting = allRows.where((row) => (row['first_dp_completed'] as int? ?? 0) == 0).length;
        final ready = allRows.length - waiting;
        final sourceCounts = <String, int>{};
        for (final row in allRows) {
          final source = (row['source'] as String? ?? '').trim();
          final key = source.isEmpty ? 'Not specified' : source;
          sourceCounts[key] = (sourceCounts[key] ?? 0) + 1;
        }
        if (rows.isEmpty) return EmptyState(title: search.text.isEmpty ? 'No new users yet' : 'No matching new users', subtitle: 'Add a new user and record the source they came from.', action: add);
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
          itemCount: rows.length + 1,
          separatorBuilder: (_, __) => const SizedBox(height: 9),
          itemBuilder: (context, i) {
            if (i == 0) {
              return Padding(padding: const EdgeInsets.only(bottom: 10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: _DesignMetricCard(label: 'Waiting for first DP', value: '$waiting', foot: 'Still new users', icon: Icons.person_add_alt_1, tint: const Color(0xFFFFF1DA), iconColor: const Color(0xFFB77A13))),
                const SizedBox(width: 10),
                Expanded(child: _DesignMetricCard(label: 'Ready to convert', value: '$ready', foot: 'Manual confirmation needed', icon: Icons.verified_outlined, tint: const Color(0xFFE8F7EF), iconColor: const Color(0xFF238653))),
              ]),
              if (sourceCounts.isNotEmpty) ...[
                const SizedBox(height: 9),
                const Text('Acquisition sources', style: TextStyle(color: muted, fontSize: 12, fontWeight: FontWeight.w800)),
                const SizedBox(height: 5),
                Wrap(spacing: 6, runSpacing: 4, children: sourceCounts.entries.map((entry) => Chip(label: Text('${entry.key} · ${entry.value}'), visualDensity: VisualDensity.compact)).toList()),
              ],
            ]));
            }
            final row = rows[i - 1];
            final firstDp = (row['first_dp_completed'] as int? ?? 0) == 1;
            return Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(row['name'] as String, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'edit') await edit(row);
                    if (v == 'convert') await convert(row);
                    if (v == 'first_dp') await markFirstDp(row);
                    if (v == 'interested') { await AppDatabase.instance.updatePotentialStatus(row['id'] as int, 'Interested'); load(); }
                    if (v == 'not_interested') { await AppDatabase.instance.updatePotentialStatus(row['id'] as int, 'Not Interested'); load(); }
                    if (v == 'do_not_contact') { await AppDatabase.instance.updatePotentialStatus(row['id'] as int, 'Do Not Contact'); load(); }
                    if (v == 'delete') await deleteProspect(row);
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit new user')),
                    if (!firstDp) const PopupMenuItem(value: 'first_dp', child: Text('Mark first DP completed')),
                    if (firstDp) const PopupMenuItem(value: 'convert', child: Text('Convert to regular user')),
                    const PopupMenuItem(value: 'interested', child: Text('Mark interested')),
                    const PopupMenuItem(value: 'not_interested', child: Text('Not interested')),
                    const PopupMenuItem(value: 'do_not_contact', child: Text('Do not contact')),
                    const PopupMenuItem(value: 'delete', textStyle: TextStyle(color: Color(0xFFD83D4C)), child: Text('Delete new user')),
                  ],
                ),
              ]),
              Row(children: [
                Expanded(child: Text(row['phone'] as String, style: const TextStyle(color: muted))),
                IconButton(
                  tooltip: 'Copy phone number',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _copyPhone(context, row['phone'] as String),
                  icon: const Icon(Icons.copy_rounded, size: 18, color: emerald),
                ),
              ]),
              Text(
                row['latest_contact_at'] == null
                    ? 'Never contacted'
                    : 'Last contacted ${_timeSinceContact(row['latest_contact_at'] as String)}',
                style: TextStyle(
                  color: row['latest_contact_at'] == null ? muted : const Color(0xFF72A8FF),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 7),
              Wrap(spacing: 6, runSpacing: 6, children: [
                Chip(label: Text(row['status'] as String), visualDensity: VisualDensity.compact),
                if ((row['language'] as String).isNotEmpty) Chip(label: Text(row['language'] as String), visualDensity: VisualDensity.compact),
                if ((row['sports'] as String).isNotEmpty) Chip(label: Text(row['sports'] as String), visualDensity: VisualDensity.compact),
              ]),
              Text('Source: ${(row['source'] as String? ?? '').trim().isEmpty ? 'Not specified' : row['source']}', style: const TextStyle(color: Color(0xFF238653), fontSize: 12, fontWeight: FontWeight.w700)),
              if (firstDp) const Text('First DP completed · Awaiting your manual conversion', style: TextStyle(color: Color(0xFF238653), fontSize: 11, fontWeight: FontWeight.w700)),
              if ((row['notes'] as String).isNotEmpty) Text(row['notes'] as String, style: const TextStyle(color: muted)),
              if ((row['contact_permission'] as int) == 0) const Text('Contact permission not recorded', style: TextStyle(color: Color(0xFFFFC36B), fontSize: 11)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 6, children: [
                OutlinedButton.icon(
                  onPressed: () => recordProspectContact(row),
                  icon: const Icon(Icons.add_call, size: 17),
                  label: const Text('Record contact'),
                ),
                TextButton.icon(
                  onPressed: () => viewProspectHistory(row),
                  icon: const Icon(Icons.history, size: 17),
                  label: const Text('Contact history'),
                ),
              ]),
            ])));
          },
        );
      },
    )),
  ])),
  );
}

class PotentialContactDialog extends StatefulWidget {
  const PotentialContactDialog({super.key, required this.potentialUserId});
  final int potentialUserId;
  @override
  State<PotentialContactDialog> createState() => _PotentialContactDialogState();
}

class _PotentialContactDialogState extends State<PotentialContactDialog> {
  final discussion = TextEditingController();
  DateTime contactAt = DateTime.now();
  DateTime? followUpAt;
  String channel = 'Phone call';
  String outcome = 'Follow-up needed';
  bool saving = false;

  @override
  void dispose() { discussion.dispose(); super.dispose(); }

  Future<DateTime?> pickDateTime(DateTime initial) async {
    final date = await AppDatePicker.show(
      context: context, initialDate: initial,
      firstDate: DateTime(2000), lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return null;
    final time = await AppTimePicker.show(
      context: context, initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  String stamp(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}  ${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

  Future<void> save() async {
    if (discussion.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add a short conversation summary.')));
      return;
    }
    setState(() => saving = true);
    try {
      await AppDatabase.instance.addPotentialContact(
        potentialUserId: widget.potentialUserId,
        contactAt: contactAt,
        channel: channel,
        discussion: discussion.text,
        outcome: outcome,
        followUpAt: followUpAt,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save contact: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Record customer contact'),
    content: SizedBox(width: 440, child: SingleChildScrollView(child: Column(
      mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        OutlinedButton.icon(
          onPressed: saving ? null : () async {
            final picked = await pickDateTime(contactAt);
            if (picked != null) setState(() => contactAt = picked);
          },
          icon: const Icon(Icons.schedule),
          label: Text('Contacted: ${stamp(contactAt)}'),
        ),
        const SizedBox(height: 10),
        AppDropdownField<String>(
          initialValue: channel,
          decoration: const InputDecoration(labelText: 'Contact method'),
          items: const ['Phone call', 'WhatsApp', 'IMO', 'SMS', 'In person', 'Other']
            .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
          onChanged: saving ? null : (v) => setState(() => channel = v ?? channel),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: discussion, minLines: 3, maxLines: 6,
          decoration: const InputDecoration(
            labelText: 'What did you talk about?',
            hintText: 'Customer questions, interests, requirements, response…',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 10),
        AppDropdownField<String>(
          initialValue: outcome,
          decoration: const InputDecoration(labelText: 'Contact outcome'),
          items: const ['Interested', 'Considering', 'Follow-up needed', 'No answer', 'Not interested', 'Converted']
            .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
          onChanged: saving ? null : (v) => setState(() => outcome = v ?? outcome),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: saving ? null : () async {
            final picked = await pickDateTime(followUpAt ?? DateTime.now().add(const Duration(days: 1)));
            if (picked != null) setState(() => followUpAt = picked);
          },
          icon: const Icon(Icons.event_available),
          label: Text(followUpAt == null ? 'Set next follow-up (optional)' : 'Next follow-up: ${stamp(followUpAt!)}'),
        ),
        if (followUpAt != null)
          TextButton(onPressed: saving ? null : () => setState(() => followUpAt = null), child: const Text('Clear follow-up')),
      ],
    ))),
    actions: [
      TextButton(onPressed: saving ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
      FilledButton(onPressed: saving ? null : save, child: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Save contact')),
    ],
  );
}

class PotentialContactHistoryDialog extends StatefulWidget {
  const PotentialContactHistoryDialog({super.key, required this.potentialUserId, required this.customerName});
  final int potentialUserId;
  final String customerName;
  @override
  State<PotentialContactHistoryDialog> createState() => _PotentialContactHistoryDialogState();
}

class _PotentialContactHistoryDialogState extends State<PotentialContactHistoryDialog> {
  late Future<List<Map<String, Object?>>> history;
  @override
  void initState() { super.initState(); load(); }
  void load() => history = AppDatabase.instance.getPotentialContactHistory(widget.potentialUserId);

  String stamp(String raw) {
    final value = DateTime.tryParse(raw)?.toLocal();
    if (value == null) return raw;
    return '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}  ${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('${widget.customerName} · Contact history'),
    content: SizedBox(width: 460, child: FutureBuilder<List<Map<String, Object?>>>(
      future: history,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) return const SizedBox(height: 100, child: Center(child: CircularProgressIndicator()));
        if (snap.hasError) return const Text('Could not load contact history.');
        final rows = snap.data ?? [];
        if (rows.isEmpty) return const SizedBox(width: 320, child: Text('No contact activity recorded yet.'));
        return ConstrainedBox(constraints: const BoxConstraints(maxHeight: 420), child: ListView.separated(
          shrinkWrap: true, itemCount: rows.length,
          separatorBuilder: (_, __) => const Divider(height: 16),
          itemBuilder: (context, index) {
            final row = rows[index];
            final follow = row['follow_up_at'] as String?;
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(stamp(row['contact_at'] as String), style: const TextStyle(color: muted, fontSize: 12)),
              const SizedBox(height: 3),
              Wrap(spacing: 6, children: [
                Chip(label: Text(row['channel'] as String), visualDensity: VisualDensity.compact),
                Chip(label: Text(row['outcome'] as String), visualDensity: VisualDensity.compact),
              ]),
              Text(row['discussion'] as String),
              if (follow != null) Text('Follow-up: ${stamp(follow)}', style: const TextStyle(color: emerald, fontSize: 12)),
              Align(alignment: Alignment.centerRight, child: IconButton(
                tooltip: 'Delete this entry',
                onPressed: () async {
                  await AppDatabase.instance.deletePotentialContact(row['id'] as int);
                  if (mounted) setState(load);
                },
                icon: const Icon(Icons.delete_outline, size: 18),
              )),
            ]);
          },
        ));
      },
    )),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
  );
}

class PotentialUserDialog extends StatefulWidget {
  const PotentialUserDialog({super.key, this.existing});
  final Map<String, Object?>? existing;
  @override
  State<PotentialUserDialog> createState() => _PotentialUserDialogState();
}
class _PotentialUserDialogState extends State<PotentialUserDialog> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final phone = TextEditingController();
  final source = TextEditingController();
  final language = TextEditingController();
  final sports = TextEditingController();
  final notes = TextEditingController();
  String status = 'Not Contacted';
  DateTime? followUpDate;
  bool permission = false;
  bool saving = false;
  @override
  void initState() {
    super.initState();
    final row = widget.existing;
    if (row != null) {
      name.text = row['name'] as String? ?? '';
      phone.text = row['phone'] as String? ?? '';
      source.text = row['source'] as String? ?? '';
      language.text = row['language'] as String? ?? '';
      sports.text = row['sports'] as String? ?? '';
      notes.text = row['notes'] as String? ?? '';
      status = row['status'] as String? ?? 'Not Contacted';
      final date = row['follow_up_date'] as String?;
      followUpDate = date == null ? null : DateTime.tryParse(date);
      permission = (row['contact_permission'] as int? ?? 0) == 1;
    }
  }
  @override
  void dispose() { name.dispose(); phone.dispose(); source.dispose(); language.dispose(); sports.dispose(); notes.dispose(); super.dispose(); }
  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      final existing = widget.existing;
      if (existing == null) {
        await AppDatabase.instance.addPotentialUser(
          name: name.text, phone: phone.text, source: source.text,
          language: language.text, sports: sports.text, notes: notes.text,
          status: status, followUpDate: followUpDate, contactPermission: permission,
        );
      } else {
        await AppDatabase.instance.updatePotentialUser(
          id: existing['id'] as int, name: name.text, phone: phone.text,
          source: source.text, language: language.text, sports: sports.text,
          notes: notes.text, status: status, followUpDate: followUpDate,
          contactPermission: permission,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } on DuplicatePhoneException catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } on DatabaseException catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.isUniqueConstraintError() ? 'This phone number is already in your prospects.' : 'Could not save this prospect.')));
    }
  }
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.existing == null ? 'Add new user' : 'Edit new user'),
    content: SizedBox(width: 420, child: Form(key: form, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextFormField(controller: name, decoration: const InputDecoration(labelText: 'Name'), validator: (v) => v == null || v.trim().isEmpty ? 'Enter a name' : null),
      const SizedBox(height: 10),
      TextFormField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone number'), validator: (v) => v == null || v.trim().length < 5 ? 'Enter a valid phone number' : null),
      const SizedBox(height: 10),
      TextField(controller: source, decoration: const InputDecoration(labelText: 'Acquisition source (e.g. Facebook, Likee)')),
      const SizedBox(height: 5),
      Wrap(spacing: 6, runSpacing: 4, children: ['Facebook', 'Facebook Boost', 'Instagram', 'Instagram Ads', 'Likee', 'Referral', 'Other'].map((value) => ActionChip(label: Text(value), onPressed: () => setState(() => source.text = value))).toList()),
      const SizedBox(height: 10),
      TextField(controller: language, decoration: const InputDecoration(labelText: 'Preferred language (optional)')),
      const SizedBox(height: 10),
      TextField(controller: sports, decoration: const InputDecoration(labelText: 'Sports interests (optional)')),
      const SizedBox(height: 10),
      AppDropdownField<String>(
        initialValue: status,
        decoration: const InputDecoration(labelText: 'New-user subcategory'),
        items: const ['Not Contacted', 'Contacted', 'Interested', 'Follow-up Required', 'Registered / Waiting for First DP', 'First DP Completed – Awaiting Manual Conversion', 'Not Interested', 'Do Not Contact'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (v) => setState(() => status = v ?? 'Not Contacted'),
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: saving ? null : () async {
          final picked = await AppDatePicker.show(
            context: context,
            initialDate: followUpDate ?? DateTime.now(),
            firstDate: DateTime.now().subtract(const Duration(days: 365)),
            lastDate: DateTime(2100),
          );
          if (picked != null) setState(() => followUpDate = picked);
        },
        icon: const Icon(Icons.event_available_outlined),
        label: Text(followUpDate == null ? 'Set follow-up date (optional)' : 'Follow-up: ${followUpDate!.toIso8601String().substring(0, 10)}'),
      ),
      const SizedBox(height: 10),
      TextField(controller: notes, maxLines: 2, decoration: const InputDecoration(labelText: 'Notes (optional)')),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero, value: permission,
        onChanged: (v) => setState(() => permission = v ?? false),
        title: const Text('Permission to contact recorded'),
        controlAffinity: ListTileControlAffinity.leading,
      ),
    ])))),
    actions: [
      TextButton(onPressed: saving ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
      FilledButton(onPressed: saving ? null : save, child: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Text(widget.existing == null ? 'Save new user' : 'Save changes')),
    ],
  );
}

class FollowUpsPage extends StatefulWidget {
  const FollowUpsPage({super.key});
  @override
  State<FollowUpsPage> createState() => _FollowUpsPageState();
}

class _FollowUpsPageState extends State<FollowUpsPage> {
  late Future<List<Object>> due;
  @override
  void initState() { super.initState(); load(); }
  void load() {
    due = Future.wait<Object>([
      AppDatabase.instance.getDueContactFollowUps(),
      AppDatabase.instance.getDuePotentialFollowUps(),
      AppDatabase.instance.getDueContactReminders(),
    ]);
  }
  Future<void> complete(bool prospect, int id) async {
    if (prospect) {
      await AppDatabase.instance.completePotentialFollowUp(id);
    } else {
      await AppDatabase.instance.completeContactFollowUp(id);
    }
    if (mounted) setState(load);
  }
  Future<void> completeReminder(int id) async {
    await AppDatabase.instance.completeContactReminder(id);
    await MatchNotificationService.cancelContactReminder(id);
    if (mounted) setState(load);
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Follow-ups due')),
    body: FutureBuilder<List<Object>>(
      future: due,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snap.hasError) return const EmptyState(title: 'Could not load follow-ups', subtitle: 'Please reopen this page and try again.');
        final contacts = snap.data?[0] as List<Map<String, Object?>>? ?? [];
        final prospects = snap.data?[1] as List<Map<String, Object?>>? ?? [];
        final reminders = snap.data?[2] as List<Map<String, Object?>>? ?? [];
        if (contacts.isEmpty && prospects.isEmpty && reminders.isEmpty) return const EmptyState(title: 'You are all caught up', subtitle: 'There are no overdue or due follow-ups.');
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
          children: [
            if (contacts.isNotEmpty) ...[
              const SectionHeading('Registered users', trailing: 'Contact follow-ups'),
              const SizedBox(height: 8),
              ...contacts.map((row) => _FollowUpTile(
                name: row['user_name'] as String? ?? 'Unknown user',
                phone: row['user_phone'] as String? ?? '',
                date: row['due_date'] as String? ?? '',
                detail: (row['reason'] as String? ?? '').isEmpty ? (row['notes'] as String? ?? '') : row['reason'] as String,
                onDone: () => complete(false, row['id'] as int),
              )),
            ],
            if (prospects.isNotEmpty) ...[
              const SizedBox(height: 18),
              const SectionHeading('Potential users', trailing: 'Prospect follow-ups'),
              const SizedBox(height: 8),
              ...prospects.map((row) => _FollowUpTile(
                name: row['name'] as String? ?? 'Unknown prospect',
                phone: row['phone'] as String? ?? '',
                date: row['follow_up_date'] as String? ?? '',
                detail: row['status'] as String? ?? '',
                onDone: () => complete(true, row['id'] as int),
              )),
            ],
            if (reminders.isNotEmpty) ...[
              const SizedBox(height: 18),
              const SectionHeading('Scheduled contact reminders', trailing: 'Repeating until done'),
              const SizedBox(height: 8),
              ...reminders.map((row) {
                final at = DateTime.tryParse(row['due_at'] as String? ?? '');
                return _FollowUpTile(
                  name: row['user_name'] as String? ?? 'User',
                  phone: row['user_phone'] as String? ?? '',
                  date: at?.toIso8601String().substring(0, 10) ?? '',
                  detail: row['reason'] as String? ?? 'Contact reminder',
                  onDone: () => completeReminder(row['id'] as int),
                );
              }),
            ],
          ],
        );
      },
    ),
  );
}

class _FollowUpTile extends StatelessWidget {
  const _FollowUpTile({required this.name, required this.phone, required this.date, required this.detail, required this.onDone});
  final String name, phone, date, detail;
  final VoidCallback onDone;
  @override
  Widget build(BuildContext context) {
    final overdue = date.isNotEmpty && date.compareTo(DateTime.now().toIso8601String().substring(0, 10)) < 0;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text('$phone\n${overdue ? 'Overdue' : 'Due today'} · $date${detail.isEmpty ? '' : '\n$detail'}'),
        isThreeLine: true,
        trailing: IconButton(
          tooltip: 'Mark follow-up complete',
          onPressed: onDone,
          icon: const Icon(Icons.check_circle_outline_rounded, color: emerald),
        ),
      ),
    );
  }
}

class ContactHistoryPage extends StatefulWidget {
  const ContactHistoryPage({super.key});
  @override
  State<ContactHistoryPage> createState() => _ContactHistoryPageState();
}

class _ContactHistoryPageState extends State<ContactHistoryPage> {
  final search = TextEditingController();
  late Future<List<Map<String, Object?>>> history;
  late Future<List<Map<String, Object?>>> users;

  @override
  void initState() {
    super.initState();
    load();
    users = AppDatabase.instance.getUsers();
    search.addListener(load);
  }

  void load() => setState(() {
    history = AppDatabase.instance.getContactHistory(search: search.text);
  });

  @override
  void dispose() {
    search.removeListener(load);
    search.dispose();
    super.dispose();
  }

  Future<void> addLog(List<Map<String, Object?>> registeredUsers) async {
    if (registeredUsers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a registered user before recording contact history.')),
      );
      return;
    }
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => ContactLogDialog(users: registeredUsers),
    );
    if (saved == true) load();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, Object?>>>(
    future: users,
    builder: (context, userSnap) {
      final registeredUsers = userSnap.data ?? [];
      return Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
          child: TextField(
            controller: search,
            decoration: const InputDecoration(
              hintText: 'Search user, phone, reason or notes',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: userSnap.connectionState == ConnectionState.waiting ? null : () => addLog(registeredUsers),
              icon: const Icon(Icons.add_comment_outlined),
              label: const Text('Record a contact'),
            ),
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Map<String, Object?>>>(
            future: history,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final rows = snap.data ?? [];
              if (rows.isEmpty) {
                return EmptyState(
                  title: search.text.isEmpty ? 'No contact history yet' : 'No matching records',
                  subtitle: 'Record calls, WhatsApp conversations, replies and follow-up dates here.',
                  action: registeredUsers.isEmpty ? null : () => addLog(registeredUsers),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 100),
                itemCount: rows.length,
                separatorBuilder: (_, __) => const SizedBox(height: 9),
                itemBuilder: (context, index) {
                  final row = rows[index];
                  final date = DateTime.tryParse(row['contact_date'] as String? ?? '');
                  final followUp = row['follow_up_date'] as String?;
                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFF183B36),
                        child: Icon(
                          row['channel'] == 'Phone' ? Icons.call_outlined : row['channel'] == 'WhatsApp' ? Icons.chat_bubble_outline : Icons.forum_outlined,
                          color: emerald,
                        ),
                      ),
                      title: Text(row['user_name'] as String? ?? 'Unknown user', style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${row['channel']} · ${row['outcome']} · ${date == null ? '' : date.toLocal().toString().substring(0, 16)}'),
                            if ((row['reason'] as String? ?? '').isNotEmpty) Text('Reason: ${row['reason']}'),
                            if ((row['response'] as String? ?? '').isNotEmpty) Text('Response: ${row['response']}'),
                            if ((row['notes'] as String? ?? '').isNotEmpty) Text(row['notes'] as String),
                            if (followUp != null) Text('Follow-up: $followUp', style: const TextStyle(color: emerald, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        if (userSnap.connectionState == ConnectionState.waiting)
          const LinearProgressIndicator(minHeight: 2),
      ]);
    },
  );
}

class ContactReminderDialog extends StatefulWidget {
  const ContactReminderDialog({super.key, required this.userId, required this.userName});
  final int userId;
  final String userName;
  @override
  State<ContactReminderDialog> createState() => _ContactReminderDialogState();
}

class _ContactReminderDialogState extends State<ContactReminderDialog> {
  final reason = TextEditingController();
  DateTime remindAt = DateTime.now().add(const Duration(hours: 1));
  bool saving = false;

  @override
  void dispose() { reason.dispose(); super.dispose(); }

  Future<void> chooseDate() async {
    final picked = await AppDatePicker.show(
      context: context,
      initialDate: remindAt,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (picked != null && mounted) {
      setState(() => remindAt = DateTime(picked.year, picked.month, picked.day, remindAt.hour, remindAt.minute));
    }
  }

  Future<void> chooseTime() async {
    final picked = await AppTimePicker.show(context: context, initialTime: TimeOfDay.fromDateTime(remindAt));
    if (picked != null && mounted) {
      setState(() => remindAt = DateTime(remindAt.year, remindAt.month, remindAt.day, picked.hour, picked.minute));
    }
  }

  Future<void> save() async {
    if (!remindAt.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Choose a future date and time.')));
      return;
    }
    setState(() => saving = true);
    try {
      final permissionGranted = await MatchNotificationService.requestPermission();
      final exactAlarmGranted = await MatchNotificationService.requestExactAlarmPermission();
      final id = await AppDatabase.instance.addContactReminder(
        userId: widget.userId, remindAt: remindAt, reason: reason.text,
      );
      await MatchNotificationService.scheduleContactReminder(
        reminderId: id, userName: widget.userName, remindAt: remindAt, reason: reason.text,
      );
      if (!permissionGranted && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reminder saved, but Android notifications are disabled. Enable notifications in app settings.')));
      } else if (!exactAlarmGranted && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reminder saved. Exact alarm access was not enabled, so Android may deliver it a little late. Enable Alarms & reminders in this app’s Android settings for on-time alerts.')));
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save reminder: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Remind me to contact ${widget.userName}'),
    content: SizedBox(width: 420, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.calendar_today_outlined, color: emerald),
        title: const Text('Reminder date'),
        subtitle: Text(DateFormat('EEEE, d MMMM yyyy').format(remindAt)),
        onTap: saving ? null : chooseDate,
      ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.schedule_rounded, color: emerald),
        title: const Text('Reminder time'),
        subtitle: Text(TimeOfDay.fromDateTime(remindAt).format(context)),
        onTap: saving ? null : chooseTime,
      ),
      TextField(controller: reason, maxLines: 2, decoration: const InputDecoration(labelText: 'Reason or note (optional)')),
      const SizedBox(height: 10),
      const Text('You will receive a notification every day at this time until you mark the reminder completed.', style: TextStyle(color: muted, fontSize: 12)),
    ]))),
    actions: [
      TextButton(onPressed: saving ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
      FilledButton(onPressed: saving ? null : save, child: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Save reminder')),
    ],
  );
}

class ContactLogDialog extends StatefulWidget {
  const ContactLogDialog({super.key, required this.users, this.initialUserId});
  final List<Map<String, Object?>> users;
  final int? initialUserId;
  @override
  State<ContactLogDialog> createState() => _ContactLogDialogState();
}

class _ContactLogDialogState extends State<ContactLogDialog> {
  final form = GlobalKey<FormState>();
  final reason = TextEditingController();
  final response = TextEditingController();
  final notes = TextEditingController();
  int? userId;
  String channel = 'WhatsApp';
  String outcome = 'Replied';
  DateTime contactDate = DateTime.now();
  DateTime? followUpDate;
  bool saving = false;

  String _preferredChannelFor(int? selectedUserId) {
    for (final user in widget.users) {
      if (user['id'] == selectedUserId) {
        return normalizeContactChannel(user['preferred_contact_method'] as String?);
      }
    }
    return 'WhatsApp';
  }

  @override
  void initState() {
    super.initState();
    if (widget.users.isNotEmpty) {
      userId = widget.initialUserId ?? widget.users.first['id'] as int;
      channel = _preferredChannelFor(userId);
    }
  }

  @override
  void dispose() {
    reason.dispose();
    response.dispose();
    notes.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate() || userId == null) return;
    setState(() => saving = true);
    try {
      await AppDatabase.instance.addContactLog(
        userId: userId!,
        contactDate: contactDate,
        channel: channel,
        reason: reason.text,
        outcome: outcome,
        response: response.text,
        notes: notes.text,
        followUpDate: followUpDate,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save contact: $e')));
      }
    }
  }

  Future<void> chooseFollowUp() async {
    final picked = await AppDatePicker.show(
      context: context,
      initialDate: followUpDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => followUpDate = picked);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Record contact'),
    content: SizedBox(
      width: 440,
      child: Form(
        key: form,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            AppDropdownField<int>(
              initialValue: userId,
              decoration: const InputDecoration(labelText: 'Registered user'),
              items: widget.users.map((u) => DropdownMenuItem<int>(
                value: u['id'] as int,
                child: Text('${u['name']} · ${u['phone']}'),
              )).toList(),
              onChanged: (v) => setState(() {
                userId = v;
                channel = _preferredChannelFor(v);
              }),
            ),
            const SizedBox(height: 10),
            AppDropdownField<String>(
              initialValue: channel,
              decoration: const InputDecoration(labelText: 'Contact channel'),
              items: const ['WhatsApp', 'Phone call', 'SMS', 'IMO', 'Other'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) => setState(() => channel = v ?? 'WhatsApp'),
            ),
            const SizedBox(height: 10),
            AppDropdownField<String>(
              initialValue: outcome,
              decoration: const InputDecoration(labelText: 'Outcome'),
              items: const ['Replied', 'No reply', 'Call completed', 'Could not reach', 'Issue reported'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) => setState(() => outcome = v ?? 'Replied'),
            ),
            const SizedBox(height: 10),
            TextFormField(controller: reason, decoration: const InputDecoration(labelText: 'Contact reason')),
            const SizedBox(height: 10),
            TextField(controller: response, maxLines: 2, decoration: const InputDecoration(labelText: 'Customer reply / feedback')),
            const SizedBox(height: 10),
            TextField(controller: notes, maxLines: 2, decoration: const InputDecoration(labelText: 'Private notes')),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Contact date: ${contactDate.toLocal().toString().substring(0, 10)}'),
              trailing: const Icon(Icons.calendar_today_outlined),
              onTap: () async {
                final picked = await AppDatePicker.show(context: context, initialDate: contactDate, firstDate: DateTime(2020), lastDate: DateTime(2100));
                if (picked != null) setState(() => contactDate = picked);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(followUpDate == null ? 'Add follow-up date (optional)' : 'Follow-up: ${followUpDate!.toLocal().toString().substring(0, 10)}'),
              trailing: Icon(followUpDate == null ? Icons.add_alarm : Icons.edit_calendar_outlined, color: emerald),
              onTap: chooseFollowUp,
            ),
            if (followUpDate != null)
              Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => setState(() => followUpDate = null), child: const Text('Clear follow-up'))),
          ]),
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: saving ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
      FilledButton(onPressed: saving ? null : save, child: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Save contact')),
    ],
  );
}

class TaskListPage extends StatefulWidget {
  const TaskListPage({super.key});
  @override State<TaskListPage> createState() => _TaskListPageState();
}

class _TaskListPageState extends State<TaskListPage> {
  late Future<List<Object?>> overview;
  @override void initState() { super.initState(); load(); }
  void load() => overview = Future.wait<Object?>([
    AppDatabase.instance.getTasks(),
    AppDatabase.instance.getTaskCompletionHeatmap(days: 84),
  ]);

  Future<void> addTask() async {
    final saved = await showDialog<bool>(context: context, builder: (_) => const TaskEditorDialog());
    if (saved == true && mounted) setState(load);
  }

  Future<void> toggleTask(Map<String, Object?> task, bool value) async {
    final id = task['id'] as int;
    final once = task['task_type'] == 'once';
    await AppDatabase.instance.completeTask(id, completed: value);
    if (once && value) {
      await MatchNotificationService.cancelTaskReminder(id);
    } else if (once && !value && (task['reminder_enabled'] as int? ?? 0) == 1) {
      await MatchNotificationService.scheduleTaskReminder(
        taskId: id, title: task['title'] as String? ?? 'Task',
        taskType: 'once', scheduledAt: DateTime.tryParse(task['scheduled_at'] as String? ?? ''),
      );
    }
    if (mounted) setState(load);
  }

  Future<void> deleteTask(Map<String, Object?> task) async {
    final id = task['id'] as int;
    final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Delete task?'),
      content: Text('Delete “${task['title']}” and its completion history?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
      ],
    ));
    if (yes != true) return;
    await MatchNotificationService.cancelTaskReminder(id);
    await AppDatabase.instance.deleteTask(id);
    if (mounted) setState(load);
  }

  @override Widget build(BuildContext context) => Scaffold(
    backgroundColor: bg,
    appBar: AppBar(title: const Text('Task List')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: addTask, icon: const Icon(Icons.add), label: const Text('Add task'),
    ),
    body: FutureBuilder<List<Object?>>(
      future: overview,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('Could not load tasks: ${snapshot.error}')));
        }
        final tasks = snapshot.data?[0] as List<Map<String, Object?>>? ?? const [];
        final heatRows = snapshot.data?[1] as List<Map<String, Object?>>? ?? const [];
        final heat = <String, int>{
          for (final row in heatRows)
            row['completed_on'] as String: (row['completed_count'] as num).toInt(),
        };
        final dailyDone = tasks.where((t) => t['task_type'] == 'daily' && (t['completed_today'] as int? ?? 0) == 1).length;
        final totalDaily = tasks.where((t) => t['task_type'] == 'daily').length;
        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 100),
          children: [
            Card(child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Expanded(child: Text('Completion activity', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                  Text('Last 12 weeks', style: TextStyle(color: muted, fontSize: 11, fontWeight: FontWeight.w600)),
                ]),
                const SizedBox(height: 5),
                Text('Today: $dailyDone of $totalDaily daily tasks completed', style: const TextStyle(color: muted, fontSize: 12)),
                const SizedBox(height: 14),
                SizedBox(height: 92, child: GridView.builder(
                  scrollDirection: Axis.horizontal,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7, mainAxisSpacing: 4, crossAxisSpacing: 4,
                  ),
                  itemCount: 84,
                  itemBuilder: (context, index) {
                    final date = DateTime.now().subtract(Duration(days: 83 - index));
                    final key = date.toIso8601String().substring(0, 10);
                    final count = heat[key] ?? 0;
                    final color = count == 0 ? const Color(0xFFF0F1F4)
                      : count == 1 ? const Color(0xFFFFD9C5)
                      : count == 2 ? const Color(0xFFFFB48D)
                      : count <= 4 ? const Color(0xFFF36B21)
                      : const Color(0xFFB9470C);
                    return Tooltip(message: '${DateFormat('MMM d').format(date)} · $count tasks completed',
                      child: Container(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))));
                  },
                )),
                const SizedBox(height: 8),
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  const Text('Less', style: TextStyle(color: muted, fontSize: 10)),
                  const SizedBox(width: 5),
                  for (final color in [const Color(0xFFF0F1F4),const Color(0xFFFFD9C5),const Color(0xFFFFB48D),const Color(0xFFF36B21),const Color(0xFFB9470C)])
                    Container(width: 11,height: 11,margin: const EdgeInsets.only(right: 3),decoration: BoxDecoration(color: color,borderRadius: BorderRadius.circular(2))),
                  const Text('More', style: TextStyle(color: muted, fontSize: 10)),
                ]),
              ]),
            )),
            const SizedBox(height: 18),
            Row(children: [
              const Expanded(child: Text('Your tasks', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
              Text('${tasks.where((t) => t['task_type'] == 'once' && (t['is_completed'] as int? ?? 0) == 0).length} one-time · $totalDaily daily',
                style: const TextStyle(color: muted, fontSize: 11)),
            ]),
            const SizedBox(height: 10),
            if (tasks.isEmpty)
              const EmptyState(title: 'No tasks yet', subtitle: 'Add a one-time or everyday task and track your progress here.')
            else
              ...tasks.map((task) {
                final once = task['task_type'] == 'once';
                final completed = once
                  ? (task['is_completed'] as int? ?? 0) == 1
                  : (task['completed_today'] as int? ?? 0) == 1;
                final due = DateTime.tryParse(task['scheduled_at'] as String? ?? '')?.toLocal();
                final reminder = (task['reminder_enabled'] as int? ?? 0) == 1;
                final subtitle = once
                  ? (due == null ? 'One-time task' : 'One-time · ${DateFormat('EEE, MMM d · h:mm a').format(due)}')
                  : 'Every day${reminder && (task['reminder_time'] as String? ?? '').isNotEmpty ? ' · Reminder ${TimeOfDay(hour:int.parse((task['reminder_time'] as String).split(':')[0]),minute:int.parse((task['reminder_time'] as String).split(':')[1])).format(context)}' : ''}';
                return Card(margin: const EdgeInsets.only(bottom: 9), child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Row(children: [
                    Checkbox(value: completed, onChanged: (v) => toggleTask(task, v ?? false), activeColor: emerald),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(task['title'] as String? ?? 'Task', style: TextStyle(fontWeight: FontWeight.w800, decoration: completed ? TextDecoration.lineThrough : null, color: completed ? muted : const Color(0xFF18202B))),
                      const SizedBox(height: 3),
                      Text(subtitle, style: const TextStyle(color: muted, fontSize: 11)),
                      if ((task['notes'] as String? ?? '').isNotEmpty)
                        Text(task['notes'] as String, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: muted, fontSize: 12)),
                      if (!once && completed) const Text('Completed today', style: TextStyle(color: Color(0xFF238653), fontSize: 11, fontWeight: FontWeight.w700)),
                    ])),
                    PopupMenuButton<String>(
                      onSelected: (v) { if (v == 'delete') deleteTask(task); },
                      itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Delete task'))],
                    ),
                  ]),
                ));
              }),
            if (tasks.isNotEmpty)
              Padding(padding: const EdgeInsets.only(top: 6), child: Text('Daily tasks can be checked off again tomorrow. One-time tasks stay completed until you reopen them.', style: TextStyle(color: muted.withValues(alpha: .9), fontSize: 11))),
          ],
        );
      },
    ),
  );
}

class TaskEditorDialog extends StatefulWidget {
  const TaskEditorDialog({super.key});
  @override State<TaskEditorDialog> createState() => _TaskEditorDialogState();
}

class _TaskEditorDialogState extends State<TaskEditorDialog> {
  final title = TextEditingController();
  final notes = TextEditingController();
  String taskType = 'once';
  DateTime taskDate = DateTime.now();
  TimeOfDay taskTime = TimeOfDay.fromDateTime(DateTime.now().add(const Duration(hours: 1)));
  TimeOfDay dailyTime = const TimeOfDay(hour: 9, minute: 0);
  bool reminderEnabled = true;
  bool saving = false;

  @override void dispose() { title.dispose(); notes.dispose(); super.dispose(); }

  Future<void> chooseDate() async {
    final picked = await AppDatePicker.show(context: context, initialDate: taskDate, firstDate: DateTime(2000), lastDate: DateTime(2100));
    if (picked != null && mounted) setState(() => taskDate = picked);
  }
  Future<void> chooseTime({required bool daily}) async {
    final current = daily ? dailyTime : taskTime;
    final picked = await AppTimePicker.show(context: context, initialTime: current);
    if (picked != null && mounted) {
      setState(() {
        if (daily) {
          dailyTime = picked;
        } else {
          taskTime = picked;
        }
      });
    }
  }
  Future<void> save() async {
    if (title.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a task name')));
      return;
    }
    final scheduledAt = DateTime(taskDate.year, taskDate.month, taskDate.day, taskTime.hour, taskTime.minute);
    final reminder = taskType == 'daily'
      ? '${dailyTime.hour.toString().padLeft(2,'0')}:${dailyTime.minute.toString().padLeft(2,'0')}'
      : null;
    setState(() => saving = true);
    try {
      final id = await AppDatabase.instance.addTask(
        title: title.text, notes: notes.text, taskType: taskType,
        scheduledAt: taskType == 'once' ? scheduledAt : null,
        reminderTime: reminder, reminderEnabled: reminderEnabled,
      );
      if (reminderEnabled) {
        try {
          await MatchNotificationService.requestPermission();
          await MatchNotificationService.scheduleTaskReminder(
            taskId: id, title: title.text.trim(), taskType: taskType,
            scheduledAt: taskType == 'once' ? scheduledAt : null,
            reminderTime: reminder,
          );
        } catch (_) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Task saved, but notifications could not be scheduled. Check notification permissions.')));
        }
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() => saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save task: $error')));
      }
    }
  }

  @override Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add task'),
    content: SingleChildScrollView(child: SizedBox(width: 420, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      TextField(controller: title, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Task name', hintText: 'e.g. Review today’s follow-ups')),
      const SizedBox(height: 12),
      TextField(controller: notes, maxLines: 2, decoration: const InputDecoration(labelText: 'Notes (optional)')),
      const SizedBox(height: 16),
      const Text('Task schedule', style: TextStyle(fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: 'once', label: Text('One-time'), icon: Icon(Icons.event_outlined)),
          ButtonSegment(value: 'daily', label: Text('Every day'), icon: Icon(Icons.repeat_rounded)),
        ],
        selected: {taskType},
        onSelectionChanged: saving ? null : (v) => setState(() => taskType = v.first),
      ),
      const SizedBox(height: 12),
      if (taskType == 'once') ...[
        ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.calendar_today_outlined, color: emerald), title: const Text('Date'), subtitle: Text(DateFormat('EEE, MMM d, yyyy').format(taskDate)), onTap: chooseDate),
        ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.access_time_rounded, color: emerald), title: const Text('Time'), subtitle: Text(taskTime.format(context)), onTap: () => chooseTime(daily: false)),
      ] else
        ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.alarm_outlined, color: emerald), title: const Text('Daily reminder time'), subtitle: Text(dailyTime.format(context)), onTap: () => chooseTime(daily: true)),
      SwitchListTile(contentPadding: EdgeInsets.zero, value: reminderEnabled, onChanged: saving ? null : (v) => setState(() => reminderEnabled = v), title: const Text('Send a reminder'), subtitle: const Text('Notification on this device')),
    ]))),
    actions: [
      TextButton(onPressed: saving ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
      FilledButton(onPressed: saving ? null : save, child: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Save task')),
    ],
  );
}

class MoreHubPage extends StatelessWidget {
  const MoreHubPage({super.key});

  void open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: bg,
    body: SafeArea(child: ListView(
    padding: const EdgeInsets.fromLTRB(18, 18, 18, 36),
    children: [
      const Text('Workspace tools', maxLines:1, overflow:TextOverflow.ellipsis, style: TextStyle(fontSize: 23, height:1.15, fontWeight: FontWeight.w800, color:Color(0xFF18202B))),
      const SizedBox(height: 6),
      const Text('Manage prospects and customer support records.', maxLines:2, style: TextStyle(color: muted, fontSize:14, height:1.35)),
      const SizedBox(height: 18),
      _MoreTile(
        icon: Icons.dashboard_customize_outlined,
        title: 'Customize Dashboard',
        subtitle: 'Reorder, hide and pin dashboard sections',
        onTap: () => open(context, const DashboardLayoutPage()),
      ),
      const SizedBox(height: 10),
      _MoreTile(
        icon: Icons.search_rounded,
        title: 'Global Search',
        subtitle: 'Find users, transactions, quizzes, tasks, issues and activity from one place',
        onTap: () => open(context, GlobalSearchPage(
          onOpenUser: (id) => open(context, UserProfilePage(userId: id, onChanged: () {})),
          onOpenReports: () => open(context, const ReportsPage()),
        )),
      ),
      const SizedBox(height: 10),
      _MoreTile(
        icon: Icons.account_balance_wallet_rounded,
        title: 'Cash Manager',
        subtitle: 'Track cash, bank and mobile wallets, income, expenses, transfers and user payouts',
        onTap: () => open(context, const CashManagerPage()),
      ),
      const SizedBox(height: 10),
      _MoreTile(
        icon: Icons.insights_rounded,
        title: 'Advanced Analytics',
        subtitle: 'Compare periods, rank DP contributions, score consistency, review bonus mix and user growth',
        onTap: () => open(context, const InsightsPage()),
      ),
      const SizedBox(height: 10),
      _MoreTile(
        icon: Icons.timeline_rounded,
        title: 'Activity Center',
        subtitle: 'One searchable timeline for DP, bonuses, contacts, tasks, quizzes and issues',
        onTap: () => open(context, ActivityCenterPage(
          onOpenUser: (id) => open(context, UserProfilePage(userId: id, onChanged: () {})),
        )),
      ),
      const SizedBox(height: 10),
      _MoreTile(
        icon: Icons.checklist_rounded,
        title: 'Task List',
        subtitle: 'One-time tasks, daily reminders and completion heatmap',
        onTap: () => open(context, const TaskListPage()),
      ),
      const SizedBox(height: 10),
      _MoreTile(
        icon: Icons.person_search_outlined,
        title: 'New User Center',
        subtitle: 'Track acquisition sources, follow-ups and first-DP conversion',
        onTap: () => open(context, const PotentialUsersPage()),
      ),
      const SizedBox(height: 10),
      _MoreTile(
        icon: Icons.quiz_outlined,
        title: 'Quiz Participants',
        subtitle: 'Manage quiz lists, participation history and winner bonuses',
        onTap: () => open(context, const QuizParticipantsPage()),
      ),
      const SizedBox(height: 10),
      _MoreTile(
        icon: Icons.receipt_long_rounded,
        title: 'Damarage Sheet Generator',
        subtitle: 'Prepare monthly offline coins, quiz, expenses and SIM-lock statements',
        onTap: () => open(context, const DamarageSheetPage()),
      ),
      const SizedBox(height: 10),
      _MoreTile(
        icon: Icons.track_changes_rounded,
        title: 'Activity status',
        subtitle: 'Active, follow-up, inactive and never-DP users',
        onTap: () => open(context, const ActivityStatusPage()),
      ),
      const SizedBox(height: 10),
      _MoreTile(
        icon: Icons.support_agent_rounded,
        title: 'Customer issues',
        subtitle: 'Complaints, requests, priorities and resolutions',
        onTap: () => open(context, const CustomerIssuesPage()),
      ),
      const SizedBox(height: 10),
      _MoreTile(
        icon: Icons.archive_outlined,
        title: 'Archived users',
        subtitle: 'View and restore archived profiles',
        onTap: () => open(context, const ArchivedUsersPage()),
      ),
      const SizedBox(height: 10),
      _MoreTile(
        icon: Icons.history_rounded,
        title: 'Audit history',
        subtitle: 'Review recorded DP and bonus deletions',
        onTap: () => open(context, const AuditHistoryPage()),
      ),
      const SizedBox(height: 10),
      _MoreTile(
        icon: Icons.cloud_upload_outlined,
        title: 'Encrypted Google Drive backup',
        subtitle: 'Upload both local databases encrypted with your own passphrase',
        onTap: () => open(context, const GoogleDriveBackupPage()),
      ),
      const SizedBox(height: 10),
      _MoreTile(
        icon: Icons.backup_outlined,
        title: 'Backup & restore',
        subtitle: 'Save a complete local backup or restore one',
        onTap: () => open(context, const BackupRestorePage()),
      ),
      const SizedBox(height: 10),
      _MoreTile(
        icon: Icons.sports_soccer_rounded,
        title: 'Sports & matches',
        subtitle: 'Save favourite teams and discover upcoming fixtures online',
        onTap: () => open(context, const SportsMatchesPage()),
      ),
      const SizedBox(height: 10),
      _MoreTile(
        icon: Icons.notifications_active_outlined,
        title: 'Notifications & reminders',
        subtitle: 'Local match alerts for opted-in users',
        onTap: () => open(context, const MatchNotificationSettingsPage()),
      ),
      const SizedBox(height: 10),
      _MoreTile(
        icon: Icons.summarize_outlined,
        title: 'Reports & export',
        subtitle: 'Review period totals and export transaction history',
        onTap: () => open(context, const ReportsPage()),
      ),
      const SizedBox(height: 10),
      _MoreTile(
        icon: Icons.stars_rounded,
        title: 'User level requirements',
        subtitle: 'Edit lifetime and monthly DP thresholds and level labels',
        onTap: () => open(context, const UserLevelSettingsPage()),
      ),
      const SizedBox(height: 10),
      _MoreTile(
        icon: Icons.settings_outlined,
        title: 'Settings',
        subtitle: 'App preferences, data checks and workspace information',
        onTap: () => open(context, const SettingsPage()),
      ),
    ],
  )),
  );
}

class _MoreTile extends StatelessWidget {
  const _MoreTile({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      leading: CircleAvatar(backgroundColor: const Color(0xFF183B36), child: Icon(icon, color: emerald)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    ),
  );
}

class UserLevelSettingsPage extends StatefulWidget {
  const UserLevelSettingsPage({super.key});

  @override
  State<UserLevelSettingsPage> createState() => _UserLevelSettingsPageState();
}

class _UserLevelSettingsPageState extends State<UserLevelSettingsPage> {
  static const keys = ['neighborly', 'low', 'medium', 'high'];
  late final List<TextEditingController> labels;
  late final List<TextEditingController> lifetime;
  late final List<TextEditingController> monthly;
  bool loading = true;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    labels = List.generate(4, (_) => TextEditingController());
    lifetime = List.generate(4, (_) => TextEditingController());
    monthly = List.generate(4, (_) => TextEditingController());
    load();
  }

  Future<void> load() async {
    final config = await AppDatabase.instance.getUserLevelConfig();
    if (!mounted) return;
    for (var i = 0; i < 4; i++) {
      labels[i].text = config.tiers[i].label;
      lifetime[i].text = config.tiers[i].lifetimeMinimum.toStringAsFixed(0);
      monthly[i].text = config.tiers[i].monthlyMinimum.toStringAsFixed(0);
    }
    setState(() => loading = false);
  }

  @override
  void dispose() {
    for (final controller in [...labels, ...lifetime, ...monthly]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? validateNumber(String? value, int index, List<TextEditingController> controllers) {
    final number = double.tryParse((value ?? '').trim());
    if (number == null || !number.isFinite || number < 0) return 'Enter a valid non-negative amount';
    if (index > 0) {
      final previous = double.tryParse(controllers[index - 1].text.trim());
      if (previous != null && number <= previous) return 'Must be greater than the level below';
    }
    return null;
  }

  Future<void> save() async {
    final parsedLifetime = lifetime.map((c) => double.tryParse(c.text.trim())).toList();
    final parsedMonthly = monthly.map((c) => double.tryParse(c.text.trim())).toList();
    if (labels.any((c) => c.text.trim().isEmpty) ||
        labels.map((c) => c.text.trim().toLowerCase()).toSet().length != 4 ||
        parsedLifetime.any((v) => v == null || !v.isFinite) ||
        parsedMonthly.any((v) => v == null || !v.isFinite)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Check that all labels are unique and all DP requirements are valid.')));
      return;
    }
    final tiers = List.generate(4, (i) => UserLevelTier(
      key: keys[i],
      label: labels[i].text.trim(),
      lifetimeMinimum: parsedLifetime[i]!,
      monthlyMinimum: parsedMonthly[i]!,
    ));
    final config = UserLevelConfig(tiers: tiers);
    try {
      config.validate();
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString().replaceFirst('Invalid argument(s): ', ''))));
      return;
    }
    setState(() => saving = true);
    try {
      await AppDatabase.instance.saveUserLevelConfig(config);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('User level requirements saved. User levels have been recalculated.')));
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() => saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save settings: $error')));
      }
    }
  }

  Widget thresholdField(String label, TextEditingController controller, int index, List<TextEditingController> controllers) =>
      Expanded(child: TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label, prefixText: 'DP '),
        validator: (value) => validateNumber(value, index, controllers),
      ));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('User level requirements')),
    body: loading
        ? const Center(child: CircularProgressIndicator())
        : ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 32), children: [
            const Text('Customize your four user levels', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text('Change each label and the minimum DP needed to reach it. Lifetime and monthly requirements are independent.', style: TextStyle(color: muted, height: 1.4)),
            const SizedBox(height: 16),
            for (var i = 3; i >= 0; i--) ...[
              Card(child: Padding(padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('LEVEL ${i + 1}', style: const TextStyle(color: emerald, fontWeight: FontWeight.w800, fontSize: 11)),
                const SizedBox(height: 10),
                TextField(controller: labels[i], decoration: const InputDecoration(labelText: 'Level label')),
                const SizedBox(height: 10),
                if (i == 0)
                  const Text('This is the starting level. Its minimum is always 0 DP.', style: TextStyle(color: muted, fontSize: 12))
                else ...[
                  Row(children: [
                    thresholdField('Lifetime minimum', lifetime[i], i, lifetime),
                    const SizedBox(width: 10),
                    thresholdField('Monthly minimum', monthly[i], i, monthly),
                  ]),
                  const SizedBox(height: 8),
                  Text('Applies from this amount up to the next level.', style: const TextStyle(color: muted, fontSize: 11)),
                ],
              ]))),
              const SizedBox(height: 10),
            ],
            const Text('The app updates the level shown on user profiles and the Users page. Your DP records are not changed.', style: TextStyle(color: muted, height: 1.4)),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: saving ? null : save,
              icon: saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save_rounded),
              label: Text(saving ? 'Saving…' : 'Save requirements'),
            ),
          ]),
  );
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool checking = false;
  String? integrityResult;

  Future<void> checkDatabase() async {
    setState(() { checking = true; integrityResult = null; });
    try {
      final valid = await AppDatabase.instance.checkIntegrity();
      if (mounted) {
        setState(() => integrityResult = valid
            ? 'Database integrity check passed.'
            : 'Database integrity check reported a problem.');
      }
    } catch (e) {
      if (mounted) setState(() => integrityResult = 'Check failed: $e');
    } finally {
      if (mounted) setState(() => checking = false);
    }
  }

  void open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text('Workspace preferences', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        const Text('Manage local reminders and protect your records.', style: TextStyle(color: muted)),
        const SizedBox(height: 16),
        Card(child: Column(children: [
          ListTile(
            leading: const Icon(Icons.stars_rounded, color: emerald),
            title: const Text('User level requirements'),
            subtitle: const Text('Customize level labels and lifetime/monthly DP thresholds'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => open(context, const UserLevelSettingsPage()),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.notifications_active_outlined, color: emerald),
            title: const Text('Notifications & quiet hours'),
            subtitle: const Text('Match alerts, reminder schedule and quiet-time settings'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => open(context, const MatchNotificationSettingsPage()),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.auto_awesome_rounded, color: emerald),
            title: const Text('Groq AI fixture search'),
            subtitle: const Text('Configure your Groq API key and free browser-search model'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => open(context, const GroqApiSettingsPage()),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.backup_outlined, color: emerald),
            title: const Text('Backup & restore'),
            subtitle: const Text('Create a backup, restore a database or review local backups'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => open(context, const BackupRestorePage()),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.summarize_outlined, color: emerald),
            title: const Text('Reports & export'),
            subtitle: const Text('Monthly DP and bonus totals with transaction export'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => open(context, const ReportsPage()),
          ),
        ])),
        const SizedBox(height: 14),
        Card(child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Database health', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 6),
            const Text('Run SQLite’s integrity check on the local workspace database.', style: TextStyle(color: muted, height: 1.4)),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: OutlinedButton.icon(
              onPressed: checking ? null : checkDatabase,
              icon: checking
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.fact_check_outlined),
              label: Text(checking ? 'Checking…' : 'Check database integrity'),
            )),
            if (integrityResult != null) ...[
              const SizedBox(height: 8),
              Text(integrityResult!, style: TextStyle(
                color: integrityResult!.contains('passed') ? emerald : amber,
                fontWeight: FontWeight.w600,
              )),
            ],
          ]),
        )),
        const SizedBox(height: 14),
        const Card(child: ListTile(
          leading: Icon(Icons.phone_android_rounded, color: emerald),
          title: Text('User Hub · Local workspace'),
          subtitle: Text('Offline-first storage. Your records remain in this app’s local SQLite database. No user messages are sent automatically.'),
        )),
      ],
    ),
  );
}


class GroqApiSettingsPage extends StatefulWidget {
  const GroqApiSettingsPage({super.key});
  @override
  State<GroqApiSettingsPage> createState() => _GroqApiSettingsPageState();
}
class _GroqApiSettingsPageState extends State<GroqApiSettingsPage> {
  static const _keyName = 'groq_api_key';
  static const _modelName = 'groq_fixture_model';
  final _storage = const FlutterSecureStorage();
  final _keyController = TextEditingController();
  bool _hasSavedKey = false, _obscure = true, _busy = false;
  String _model = 'openai/gpt-oss-20b';
  String? _status;
  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { _keyController.dispose(); super.dispose(); }
  Future<void> _load() async {
    try {
      await _storage.delete(key: 'google_gemini_api_key');
      final values = await Future.wait([_storage.read(key: _keyName), _storage.read(key: _modelName)]);
      if (!mounted) return;
      setState(() {
        _hasSavedKey = values[0] != null && values[0]!.isNotEmpty;
        if (values[1] == 'openai/gpt-oss-120b') _model = values[1]!;
      });
    } catch (e) { if (mounted) setState(() => _status = 'Secure storage error: $e'); }
  }
  Future<String> _currentKey() async => _keyController.text.trim().isNotEmpty
      ? _keyController.text.trim() : (await _storage.read(key: _keyName) ?? '');
  Future<void> _save() async {
    final key = _keyController.text.trim();
    if (key.isEmpty) { setState(() => _status = 'Paste your Groq API key first.'); return; }
    setState(() { _busy = true; _status = null; });
    try {
      await _storage.write(key: _keyName, value: key);
      await _storage.write(key: _modelName, value: _model);
      if (mounted) setState(() { _hasSavedKey = true; _keyController.clear(); _status = 'Groq API key saved securely on this device.'; });
    } catch (e) { if (mounted) setState(() => _status = 'Could not save key: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  Future<void> _test() async {
    setState(() { _busy = true; _status = null; });
    try {
      final key = await _currentKey();
      if (key.isEmpty) throw const FormatException('Enter or save your API key first.');
      await GroqFixtureService.testConnection(key, model: _model);
      if (mounted) setState(() => _status = 'Connection successful. Groq is ready.');
    } catch (e) { if (mounted) setState(() => _status = 'Connection failed: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  Future<void> _remove() async {
    setState(() { _busy = true; _status = null; });
    try {
      await _storage.delete(key: _keyName); await _storage.delete(key: _modelName);
      if (mounted) setState(() { _hasSavedKey = false; _keyController.clear(); _status = 'Saved Groq key removed from this device.'; });
    } catch (e) { if (mounted) setState(() => _status = 'Could not remove key: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Groq AI fixtures')),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('AI fixture discovery', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text('Use Groq browser search to find fixtures for saved sports, teams, players and competitions over the next seven days.', style: TextStyle(color: muted, height: 1.45)),
        const SizedBox(height: 16),
        AppDropdownField<String>(
          initialValue: _model, decoration: const InputDecoration(labelText: 'Free browser-search model'),
          items: const [
            DropdownMenuItem(value: 'openai/gpt-oss-20b', child: Text('GPT-OSS 20B · recommended')),
            DropdownMenuItem(value: 'openai/gpt-oss-120b', child: Text('GPT-OSS 120B')),
          ],
          onChanged: _busy ? null : (v) => setState(() => _model = v ?? 'openai/gpt-oss-20b'),
        ),
        const SizedBox(height: 12),
        TextField(controller: _keyController, obscureText: _obscure, autocorrect: false, enableSuggestions: false,
          decoration: InputDecoration(labelText: 'Groq API key', hintText: _hasSavedKey ? 'A key is saved securely on this device' : 'Paste your API key',
            prefixIcon: const Icon(Icons.key_rounded), suffixIcon: IconButton(
              onPressed: () => setState(() => _obscure = !_obscure),
              icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined)))),
        const SizedBox(height: 12),
        SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: _busy ? null : _save, icon: const Icon(Icons.save_rounded), label: const Text('Save API key securely'))),
        const SizedBox(height: 8),
        SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: _busy ? null : _test,
          icon: _busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.wifi_tethering_rounded), label: const Text('Test connection'))),
        if (_hasSavedKey) TextButton.icon(onPressed: _busy ? null : _remove, icon: const Icon(Icons.delete_outline_rounded), label: const Text('Remove saved key')),
        if (_status != null) Text(_status!, style: TextStyle(color: _status!.contains('successful') || _status!.contains('saved securely') ? emerald : amber)),
      ]))),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Get a free Groq API key', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 8),
        const Text('1. Open Groq Console.\n2. Sign in or create an account.\n3. Open API Keys, create a key and paste it above.', style: TextStyle(color: muted, height: 1.6)),
        const SizedBox(height: 10),
        SizedBox(width: double.infinity, child: OutlinedButton.icon(
          onPressed: () => launchGroqKeyPage(context), icon: const Icon(Icons.open_in_new_rounded), label: const Text('Open Groq API Keys'))),
      ]))),
      const SizedBox(height: 12),
      const Text('Free-plan models have request and token limits that vary by model and account. Groq browser search supports GPT-OSS 20B and 120B. Search is manual, limited to the next seven days, and depends on public sources. Verify fixtures before saving. Only sports-interest terms and anonymous profile references are sent—not user names, phone numbers, DP or bonus records.', style: TextStyle(color: muted, fontSize: 12, height: 1.5)),
    ]),
  );
}
Future<void> launchGroqKeyPage(BuildContext context) async {
  await launchUrl(Uri.parse('https://console.groq.com/keys'), mode: LaunchMode.externalApplication);
}

class MatchNotificationSettingsPage extends StatefulWidget {
  const MatchNotificationSettingsPage({super.key});
  @override
  State<MatchNotificationSettingsPage> createState() => _MatchNotificationSettingsPageState();
}

class _MatchNotificationSettingsPageState extends State<MatchNotificationSettingsPage> {
  bool enabled = false;
  bool dpTimeEnabled = false;
  bool loading = true;
  bool busy = false;
  bool quietHoursEnabled = false;
  TimeOfDay quietStart = const TimeOfDay(hour: 22, minute: 0);
  TimeOfDay quietEnd = const TimeOfDay(hour: 7, minute: 0);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      enabled = prefs.getBool('match_reminders_enabled') ?? false;
      dpTimeEnabled = prefs.getBool('dp_time_reminders_enabled') ?? false;
      quietHoursEnabled = prefs.getBool('quiet_hours_enabled') ?? false;
      final start = prefs.getInt('quiet_hours_start_minute') ?? 1320;
      final end = prefs.getInt('quiet_hours_end_minute') ?? 420;
      quietStart = TimeOfDay(hour: start ~/ 60, minute: start % 60);
      quietEnd = TimeOfDay(hour: end ~/ 60, minute: end % 60);
      loading = false;
    });
  }

  Future<void> _toggle(bool value) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value) {
        final granted = await MatchNotificationService.requestPermission();
        if (!granted) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Notification permission was not granted. Enable it in Android settings to receive match reminders.')),
            );
          }
          return;
        }
        final exactAllowed = await MatchNotificationService.requestExactAlarmPermission();
        if (!exactAllowed) {
          throw StateError('Allow User Hub under Android Settings > Apps > Special app access > Alarms & reminders to receive scheduled notifications on time.');
        }
        await prefs.setBool('match_reminders_enabled', true);
        await MatchNotificationService.rescheduleAllUpcoming();
      } else {
        await prefs.setBool('match_reminders_enabled', false);
        await MatchNotificationService.rescheduleAllUpcoming();
      }
      if (mounted) setState(() => enabled = value);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update notification settings: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _toggleDpTime(bool value) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value) {
        final granted = await MatchNotificationService.requestPermission();
        if (!granted) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Notification permission was not granted. Enable it in Android settings to receive reminders.')),
            );
          }
          return;
        }
        final exactAllowed = await MatchNotificationService.requestExactAlarmPermission();
        if (!exactAllowed) {
          throw StateError('Allow User Hub under Android Settings > Apps > Special app access > Alarms & reminders to receive scheduled notifications on time.');
        }
      }
      await prefs.setBool('dp_time_reminders_enabled', value);
      await MatchNotificationService.rescheduleAllUpcoming();
      if (mounted) setState(() => dpTimeEnabled = value);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update usual DP-time reminders: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  int _minuteOfDay(TimeOfDay time) => time.hour * 60 + time.minute;

  String _timeLabel(TimeOfDay time) => time.format(context);

  Future<void> _toggleQuietHours(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('quiet_hours_enabled', value);
    if (!mounted) return;
    setState(() => quietHoursEnabled = value);
    if (enabled || dpTimeEnabled) await MatchNotificationService.rescheduleAllUpcoming();
  }

  Future<void> _chooseQuietTime({required bool isStart}) async {
    final picked = await AppTimePicker.show(
      context: context,
      initialTime: isStart ? quietStart : quietEnd,
      helpText: isStart ? 'Quiet hours start' : 'Quiet hours end',
    );
    if (picked == null || !mounted) return;
    final nextStart = isStart ? picked : quietStart;
    final nextEnd = isStart ? quietEnd : picked;
    if (_minuteOfDay(nextStart) == _minuteOfDay(nextEnd)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Quiet hours start and end must be different.')),
      );
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('quiet_hours_start_minute', _minuteOfDay(nextStart));
    await prefs.setInt('quiet_hours_end_minute', _minuteOfDay(nextEnd));
    if (!mounted) return;
    setState(() { quietStart = nextStart; quietEnd = nextEnd; });
    if (enabled || dpTimeEnabled) await MatchNotificationService.rescheduleAllUpcoming();
  }

  Future<void> _test() async {
    try {
      await MatchNotificationService.showTestNotification();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Test notification sent to this device.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not send test notification: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Notifications & reminders')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Card(child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              CircleAvatar(backgroundColor: Color(0xFF183B36), child: Icon(Icons.notifications_active_outlined, color: emerald)),
              SizedBox(width: 12),
              Expanded(child: Text('Local match reminders', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
            ]),
            const SizedBox(height: 12),
            const Text(
              'Get a reminder 30 minutes before a saved match when it matches a registered user’s saved sports interests and that user has opted in to match alerts. If the match is less than 30 minutes away, the reminder is scheduled for match time.',
              style: TextStyle(color: muted, height: 1.5),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Enable match reminders'),
              subtitle: Text(enabled ? 'Reminders are enabled on this device' : 'Reminders are currently off'),
              value: enabled,
              onChanged: loading || busy ? null : _toggle,
            ),
            if (busy || loading) const LinearProgressIndicator(),
          ]),
        )),
        const SizedBox(height: 12),
        Card(child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Usual DP-time reminders', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 4),
            const Text('A daily operator-only alert at the average DP-entry time from the last 30 days. It requires at least three recorded DP entries and excludes archived and Do Not Contact users.', style: TextStyle(color: muted, height: 1.4)),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Enable usual DP-time reminders'),
              subtitle: Text(dpTimeEnabled ? 'Daily reminders are enabled' : 'Daily reminders are off'),
              value: dpTimeEnabled,
              onChanged: loading || busy ? null : _toggleDpTime,
            ),
          ]),
        )),
        const SizedBox(height: 12),
        Card(child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Quiet hours', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 4),
            const Text('Avoid match reminder notifications during your chosen rest period. If quiet hours end after a match starts, that reminder is skipped.', style: TextStyle(color: muted, height: 1.4)),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Enable quiet hours'),
              subtitle: Text(quietHoursEnabled ? 'Reminders are paused during this time' : 'Quiet hours are off'),
              value: quietHoursEnabled,
              onChanged: loading ? null : _toggleQuietHours,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Start'),
              subtitle: Text(_timeLabel(quietStart)),
              trailing: const Icon(Icons.access_time_rounded, color: emerald),
              enabled: !loading,
              onTap: loading ? null : () => _chooseQuietTime(isStart: true),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('End'),
              subtitle: Text(_timeLabel(quietEnd)),
              trailing: const Icon(Icons.access_time_rounded, color: emerald),
              enabled: !loading,
              onTap: loading ? null : () => _chooseQuietTime(isStart: false),
            ),
          ]),
        )),
        const SizedBox(height: 12),
        Card(child: Column(children: [
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined, color: emerald),
            title: const Text('Operator-only notifications'),
            subtitle: const Text('These alerts appear on this device. The app does not send messages to users. Only users with Match alerts opted in are considered.'),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.notifications_outlined, color: emerald),
            title: const Text('Send test notification'),
            subtitle: const Text('Check whether Android notifications are working.'),
            enabled: !busy && (enabled || dpTimeEnabled),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: busy || (!enabled && !dpTimeEnabled) ? null : _test,
          ),
        ])),
        const SizedBox(height: 10),
        const Text(
          'Fixture discovery searches Google News for saved teams and competitions. Search results are suggestions, not a complete or verified worldwide fixture feed. Review match date and local time before saving. Android notification permission and battery settings can affect delivery.',
          style: TextStyle(color: muted, fontSize: 12, height: 1.5),
        ),
      ],
    ),
  );
}

class ActivityStatusPage extends StatefulWidget {
  const ActivityStatusPage({super.key});
  @override
  State<ActivityStatusPage> createState() => _ActivityStatusPageState();
}

class _ActivityStatusPageState extends State<ActivityStatusPage> {
  static const statuses = ['All', 'Active', 'Follow-up', 'Inactive', 'Long inactive', 'Very long inactive', 'Never DP'];
  String selected = 'All';
  late Future<List<Map<String, Object?>>> future;

  @override
  void initState() {
    super.initState();
    future = AppDatabase.instance.getActivityStatusUsers();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Activity status')),
    body: FutureBuilder<List<Map<String, Object?>>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Center(child: Text('Could not load activity status.'));
        }
        final all = snapshot.data ?? [];
        final rows = selected == 'All'
            ? all
            : all.where((row) => row['activity_status'] == selected).toList();
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
            child: Wrap(spacing: 8, runSpacing: 8, children: statuses.map((status) {
              final count = status == 'All'
                  ? all.length
                  : all.where((row) => row['activity_status'] == status).length;
              return ChoiceChip(
                label: Text('$status ($count)'),
                selected: selected == status,
                onSelected: (_) => setState(() => selected = status),
              );
            }).toList()),
          ),
          Expanded(
            child: rows.isEmpty
                ? const EmptyState(
                    title: 'No users in this group',
                    subtitle: 'Users will appear here when their DP activity matches this status.',
                    icon: Icons.people_outline_rounded,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
                    itemCount: rows.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final row = rows[index];
                      final status = row['activity_status'] as String;
                      final days = row['days_since_last_dp'] as int?;
                      final detail = days == null
                          ? 'No DP recorded'
                          : days == 0 ? 'Last DP today' : 'Last DP $days day(s) ago';
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFF183B36),
                            child: Icon(
                              status == 'Active' ? Icons.bolt_rounded : Icons.schedule_rounded,
                              color: status == 'Active' ? emerald : amber,
                            ),
                          ),
                          title: Text(row['name'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('$detail · $status', style: const TextStyle(color: muted)),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => UserProfilePage(
                              userId: row['id'] as int,
                              onChanged: () => setState(() {
                                future = AppDatabase.instance.getActivityStatusUsers();
                              }),
                            ),
                          )),
                        ),
                      );
                    },
                  ),
          ),
        ]);
      },
    ),
  );
}

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});
  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  late Future<List<Object>> report;
  bool exporting = false;
  DateTime? customStart;
  DateTime? customEnd;
  String rowSearch = '';
  String typeFilter = 'All';

  DateTime get nextMonth => DateTime(month.year, month.month + 1);
  DateTime get reportStart => customStart ?? month;
  DateTime get reportEndExclusive => customEnd == null ? nextMonth : DateTime(customEnd!.year, customEnd!.month, customEnd!.day + 1);
  String get reportLabel => customStart == null ? DateFormat('MMMM yyyy').format(month) : '${DateFormat('d MMM yyyy').format(reportStart)} – ${DateFormat('d MMM yyyy').format(customEnd!)}';
  @override
  void initState() { super.initState(); load(); }
  void load() {
    report = Future.wait<Object>([
      AppDatabase.instance.getReportTotals(reportStart, reportEndExclusive),
      AppDatabase.instance.getReportRows(reportStart, reportEndExclusive),
    ]);
  }

  Future<void> chooseMonth() async {
    final picked = await AppDatePicker.show(
      context: context,
      initialDate: month,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Choose a date in the report month',
    );
    if (picked != null && mounted) setState(() { month = DateTime(picked.year, picked.month); customStart = null; customEnd = null; load(); });
  }

  Future<void> chooseRange() async {
    final picked = await showDateRangePicker(
      context: context, firstDate: DateTime(2020), lastDate: DateTime(2100),
      initialDateRange: DateTimeRange(start: reportStart, end: customEnd ?? nextMonth.subtract(const Duration(days: 1))),
      helpText: 'Choose report date range',
    );
    if (picked != null && mounted) {
      setState(() {
        customStart = DateTime(picked.start.year, picked.start.month, picked.start.day);
        customEnd = DateTime(picked.end.year, picked.end.month, picked.end.day);
        load();
      });
    }
  }

  String csvCell(Object? value) {
    final text = value?.toString() ?? '';
    return '"${text.replaceAll('"', '""')}"';
  }

  Future<void> exportCsv(List<Map<String, Object?>> rows) async {
    setState(() => exporting = true);
    try {
      const headers = ['Type', 'Date', 'User', 'Phone', 'Amount (coins)', 'DP count', 'Reason', 'Notes'];
      final lines = <String>[headers.map(csvCell).join(',')];
      for (final row in rows) {
        lines.add([
          row['type'], row['transaction_date'], row['user_name'], row['phone'],
          row['amount'], row['item_count'], row['reason'], row['notes'],
        ].map(csvCell).join(','));
      }
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/user-hub-report-${DateFormat('yyyyMMdd').format(reportStart)}-${DateFormat('yyyyMMdd').format(reportEndExclusive.subtract(const Duration(days: 1)))}.csv');
      await file.writeAsString(lines.join('\n'), flush: true);
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path)], text: 'User Hub monthly report'));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not export this report.')));
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  Future<void> exportPdf(
    List<Map<String, Object?>> rows,
    Map<String, num> totals,
  ) async {
    setState(() => exporting = true);
    try {
      final pdf = pw.Document();
      final monthLabel = reportLabel;
      final headers = [
        'Type', 'Date', 'User', 'Phone', 'Amount', 'DP count', 'Reason', 'Notes',
      ];
      final tableRows = <List<String>>[
        headers,
        ...rows.map((row) => [
          row['type']?.toString() ?? '',
          row['transaction_date']?.toString() ?? '',
          row['user_name']?.toString() ?? '',
          row['phone']?.toString() ?? '',
          row['amount']?.toString() ?? '0',
          row['item_count']?.toString() ?? '',
          row['reason']?.toString() ?? '',
          row['notes']?.toString() ?? '',
        ]),
      ];
      pdf.addPage(pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text('User Hub · Monthly Report',
                style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
          ),
          pw.Text('Period: $monthLabel'),
          pw.SizedBox(height: 8),
          pw.Wrap(spacing: 24, runSpacing: 6, children: [
            pw.Text('DP total: ${totals['dp'] ?? 0} coins'),
            pw.Text('Bonus total: ${totals['bonus'] ?? 0} coins'),
            pw.Text('DP records: ${totals['dp_count'] ?? 0}'),
            pw.Text('Bonus records: ${totals['bonus_count'] ?? 0}'),
            pw.Text('Transactions: ${rows.length}'),
          ]),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headers: headers,
            data: tableRows.skip(1).toList(),
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
              fontSize: 8,
            ),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey800),
            cellStyle: const pw.TextStyle(fontSize: 7),
            cellAlignment: pw.Alignment.centerLeft,
            cellPadding: const pw.EdgeInsets.all(4),
            border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.4),
            columnWidths: {
              0: const pw.FlexColumnWidth(0.8),
              1: const pw.FlexColumnWidth(1.0),
              2: const pw.FlexColumnWidth(1.2),
              3: const pw.FlexColumnWidth(1.2),
              4: const pw.FlexColumnWidth(0.8),
              5: const pw.FlexColumnWidth(0.6),
              6: const pw.FlexColumnWidth(1.0),
              7: const pw.FlexColumnWidth(1.5),
            },
          ),
        ],
      ));
      final directory = await getTemporaryDirectory();
      final file = File(
        '${directory.path}/user-hub-report-${DateFormat('yyyyMMdd').format(reportStart)}-${DateFormat('yyyyMMdd').format(reportEndExclusive.subtract(const Duration(days: 1)))}.pdf',
      );
      await file.writeAsBytes(await pdf.save(), flush: true);
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path)],
        text: 'User Hub monthly report · $monthLabel',
      ));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not create the PDF report.')),
        );
      }
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Reports & export')),
    body: FutureBuilder<List<Object>>(
      future: report,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snap.hasError) return const EmptyState(title: 'Report unavailable', subtitle: 'Please try again.');
        final totals = snap.data![0] as Map<String, num>;
        final rows = snap.data![1] as List<Map<String, Object?>>;
        final filteredRows = ReportRowFilter.apply(rows, typeFilter: typeFilter, search: rowSearch);
        final dp = totals['dp'] ?? 0;
        final bonus = totals['bonus'] ?? 0;
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Row(children: [
              Expanded(child: OutlinedButton.icon(onPressed: chooseMonth, icon: const Icon(Icons.calendar_month), label: Text(DateFormat('MMM yyyy').format(month)))),
              const SizedBox(width: 8),
              Expanded(child: OutlinedButton.icon(onPressed: chooseRange, icon: const Icon(Icons.date_range_rounded), label: Text(customStart == null ? 'Custom range' : reportLabel, maxLines: 1, overflow: TextOverflow.ellipsis))),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: MetricCard(label: 'DP total', value: dp.toString(), icon: Icons.account_balance_wallet_outlined)),
              const SizedBox(width: 10),
              Expanded(child: MetricCard(label: 'Bonus total', value: bonus.toString(), icon: Icons.card_giftcard_outlined)),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: MetricCard(label: 'DP records', value: '${totals['dp_count']}', icon: Icons.receipt_long_outlined)),
              const SizedBox(width: 10),
              Expanded(child: MetricCard(label: 'Bonus records', value: '${totals['bonus_count']}', icon: Icons.redeem_outlined)),
            ]),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: exporting ? null : () => exportCsv(filteredRows),
              icon: const Icon(Icons.file_download_outlined),
              label: Text(exporting ? 'Preparing export…' : 'Export transaction CSV'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: exporting ? null : () => exportPdf(filteredRows, totals),
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: Text(exporting ? 'Preparing export…' : 'Export monthly PDF report'),
            ),
            const SizedBox(height: 18),
            const SectionHeading('Transaction preview', trailing: 'Filter before export'),
            const SizedBox(height: 8),
            TextField(onChanged: (value) => setState(() => rowSearch = value), decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'Filter by user, phone, reason or notes')),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(initialValue: typeFilter, decoration: const InputDecoration(labelText: 'Transaction type'), items: const [DropdownMenuItem(value: 'All', child: Text('All transactions')), DropdownMenuItem(value: 'DP', child: Text('DP only')), DropdownMenuItem(value: 'Bonus', child: Text('Bonus only')), DropdownMenuItem(value: 'Quiz Bonus', child: Text('Quiz bonus only'))], onChanged: (value) => setState(() => typeFilter = value ?? 'All')),
            const SizedBox(height: 8),
            Text('${filteredRows.length} matching of ${rows.length} transactions · Period totals above include all records.', style: const TextStyle(color: muted, fontSize: 12)),
            const SizedBox(height: 8),
            if (filteredRows.isEmpty)
              const EmptyState(title: 'No transactions this month', subtitle: 'DP and bonus records will appear here.')
            else
              ...filteredRows.take(100).map((row) => Card(
                margin: const EdgeInsets.only(bottom: 7),
                child: ListTile(
                  title: Text('${row['user_name']} · ${row['type']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${row['transaction_date']} · ${row['reason'] ?? ''}'),
                  trailing: Text('${row['amount']}', style: const TextStyle(color: emerald, fontWeight: FontWeight.w800)),
                ),
              )),
            if (filteredRows.length > 100) Text('Showing 100 of ${filteredRows.length} matching transactions. Exports include all filtered records.', style: const TextStyle(color: muted)),
          ],
        );
      },
    ),
  );
}

class FixtureDiscoveryPage extends StatefulWidget {
  const FixtureDiscoveryPage({super.key});
  @override
  State<FixtureDiscoveryPage> createState() => _FixtureDiscoveryPageState();
}

class _FixtureDiscoveryPageState extends State<FixtureDiscoveryPage> {
  final query = TextEditingController();
  bool loading = false;
  String? error;
  List<FixtureSearchResult> results = [];
  List<Map<String, Object?>> interests = [];
  String? aiStatus;
  final _groqStorage = const FlutterSecureStorage();
  @override
  void initState() { super.initState(); _loadInterests(); }
  @override
  void dispose() { query.dispose(); super.dispose(); }

  Future<void> _loadInterests() async {
    try {
      final rows = await AppDatabase.instance.getSportsInterests();
      if (!mounted) return;
      setState(() => interests = rows);
      // Automatically discover upcoming fixtures from public schedule pages.
      await _searchUpcoming();
    } catch (e) {
      if (mounted) setState(() => error = 'Could not load saved sports interests: $e');
    }
  }

  Future<void> _searchCustom() async {
    if (query.text.trim().isEmpty) return;
    await _run(() => FixtureDiscoveryService.search(query.text.trim()));
  }

  Future<void> _searchUpcoming() async {
    aiStatus = null;
    await _run(() async {
      final combined = <FixtureSearchResult>[];
      final seen = <String>{};
      try {
        for (final result in await FixtureDiscoveryService.searchUpcomingFixtures(days: 7)) {
          final key = '${result.title.toLowerCase()}|${result.matchStartAt?.toIso8601String() ?? result.url}';
          if (seen.add(key)) combined.add(result);
        }
      } catch (_) {}
      try {
        for (final result in await FixtureDiscoveryService.searchSavedInterests(interests)) {
          final key = result.url.isEmpty ? result.title : result.url;
          if (seen.add(key)) combined.add(result);
        }
      } catch (_) {}

      final apiKey = await _groqStorage.read(key: 'groq_api_key') ?? '';
      final selectedModel = await _groqStorage.read(key: 'groq_fixture_model') ?? 'openai/gpt-oss-20b';
      if (apiKey.isEmpty) {
        aiStatus = 'Groq AI is not set up yet. Add your API key in Settings to enable seven-day AI searches.';
      } else {
        try {
          for (final result in await GroqFixtureService.searchSavedInterests(
            apiKey: apiKey, interests: interests, days: 7, model: selectedModel,
          )) {
            final key = '${result.title.toLowerCase()}|${result.matchStartAt?.toIso8601String() ?? result.url}';
            if (seen.add(key)) combined.add(result);
          }
          aiStatus = 'Groq AI browser search completed for the next seven days.';
        } catch (e) { aiStatus = 'Groq AI search unavailable: $e'; }
      }
      combined.sort((a, b) {
        if (a.matchStartAt == null && b.matchStartAt == null) return 0;
        if (a.matchStartAt == null) return 1;
        if (b.matchStartAt == null) return -1;
        return a.matchStartAt!.compareTo(b.matchStartAt!);
      });
      return combined;
    });
    if (mounted) setState(() {});
  }

  Future<void> _run(Future<List<FixtureSearchResult>> Function() action) async {
    setState(() { loading = true; error = null; results = []; });
    try {
      final found = await action();
      if (mounted) setState(() => results = found);
      if (found.isEmpty && mounted) {
        setState(() => error = 'No results were found. Try a team name, league or a broader search.');
      }
    } catch (e) {
      if (mounted) setState(() => error = 'Fixture search failed: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _review(FixtureSearchResult result) async {
    final pair = FixtureDiscoveryService.parseTeams(result.title);
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => MatchDialog(
        initialHomeTeam: pair?['home'] ?? '',
        initialAwayTeam: pair?['away'] ?? '',
        sourceUrl: result.url,
        notes: 'Found by online fixture search. Verify the official fixture date and local start time before saving.\n${result.title}',
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Fixture saved to your match calendar.')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Find fixtures online')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Card(child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.travel_explore_rounded, color: emerald),
              SizedBox(width: 9),
              Expanded(child: Text('Search match fixtures', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
            ]),
            const SizedBox(height: 8),
            const Text('Searches public sports schedules, saved-team results and Groq AI browser search for fixtures in the next seven days. Exact kickoff times are shown in Bangladesh time (UTC+6). Results depend on public source coverage.', style: TextStyle(color: muted, height: 1.45)),
            const SizedBox(height: 14),
            SizedBox(width: double.infinity, child: FilledButton.icon(
              onPressed: loading ? null : _searchUpcoming,
              icon: const Icon(Icons.travel_explore_rounded),
              label: const Text('Find matches · next 7 days'),
            )),
            const SizedBox(height: 8),
            SizedBox(width: double.infinity, child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GroqApiSettingsPage())),
              icon: const Icon(Icons.auto_awesome_rounded),
              label: const Text('Set up Groq AI'),
            )),
            if (aiStatus != null) Padding(
              padding: const EdgeInsets.only(top: 9),
              child: Text(aiStatus!, style: TextStyle(color: aiStatus!.contains('completed') ? emerald : amber, fontSize: 12)),
            ),
            if (interests.isEmpty) const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Add favourite teams or competitions in User interests first.', style: TextStyle(color: amber, fontSize: 12)),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: query,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _searchCustom(),
              decoration: InputDecoration(
                hintText: 'Search any team, league or match',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(onPressed: query.clear, icon: const Icon(Icons.close)),
              ),
            ),
            const SizedBox(height: 9),
            SizedBox(width: double.infinity, child: OutlinedButton.icon(
              onPressed: loading ? null : _searchCustom,
              icon: const Icon(Icons.search_rounded),
              label: const Text('Search the web'),
            )),
            if (loading) const Padding(
              padding: EdgeInsets.only(top: 14),
              child: LinearProgressIndicator(),
            ),
          ]),
        )),
        if (error != null) Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Text(error!, style: const TextStyle(color: amber)),
        ),
        if (results.isNotEmpty) ...[
          const SizedBox(height: 18),
          SectionHeading('Search results', trailing: '${results.length} found'),
          const SizedBox(height: 10),
          for (final result in results) ...[
            Card(child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (result.imageUrl.isNotEmpty)
                  ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.network(
                    result.imageUrl, height: 150, width: double.infinity, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  )),
                if (result.imageUrl.isNotEmpty) const SizedBox(height: 10),
                Text(result.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                if (result.matchedUsers.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text('For: ${result.matchedUsers.join(', ')}', style: const TextStyle(color: emerald, fontSize: 12, fontWeight: FontWeight.w700)),
                ],
                const SizedBox(height: 7),
                Text('${result.source} · ${result.matchStartAt == null ? (result.publishedAt.isEmpty ? 'Schedule time not confirmed — open source to verify' : 'Article: ${result.publishedAt}') : DateFormat('EEE, d MMM · hh:mm a').format(result.matchStartAt!.toUtc().add(const Duration(hours: 6)))}${result.matchStartAt == null ? '' : ' Bangladesh time'}', style: const TextStyle(color: muted, fontSize: 11)),
                const SizedBox(height: 10),
                Align(alignment: Alignment.centerRight, child: FilledButton.tonalIcon(
                  onPressed: () => _review(result),
                  icon: const Icon(Icons.playlist_add_check_rounded),
                  label: const Text('Review & add fixture'),
                )),
              ]),
            )),
            const SizedBox(height: 8),
          ],
          const Padding(
            padding: EdgeInsets.only(bottom: 20),
            child: Text("Groq AI results must be checked against the linked source before saving. Search results may be incomplete or delayed. Only fixtures with an exact scheduled kickoff time are included in AI results.", style: TextStyle(color: muted, fontSize: 12, height: 1.45)),
          ),
        ],
      ],
    ),
  );
}

class SportsMatchesPage extends StatefulWidget {
  const SportsMatchesPage({super.key});
  @override
  State<SportsMatchesPage> createState() => _SportsMatchesPageState();
}

class _SportsMatchesPageState extends State<SportsMatchesPage> {
  String section = 'matches';
  final search = TextEditingController();
  late Future<List<Map<String, Object?>>> matches;
  late Future<List<Map<String, Object?>>> interests;
  @override
  void initState() { super.initState(); load(); search.addListener(_reload); }
  void _reload() { if (mounted) setState(load); }
  void load() {
    matches = AppDatabase.instance.getMatches(search: search.text);
    interests = AppDatabase.instance.getSportsInterests();
  }
  @override
  void dispose() { search.removeListener(_reload); search.dispose(); super.dispose(); }
  Future<void> addMatch() async {
    final saved = await showDialog<bool>(context: context, builder: (_) => const MatchDialog());
    if (saved == true && mounted) setState(load);
  }
  Future<void> addInterest() async {
    final users = await AppDatabase.instance.getUsers();
    if (!mounted) return;
    if (users.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add a registered user first.')));
      return;
    }
    final saved = await showDialog<bool>(context: context, builder: (_) => SportsInterestDialog(users: users));
    if (saved == true && mounted) setState(load);
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Sports & matches'),
      actions: [
        IconButton(
          tooltip: 'Find fixtures online',
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FixtureDiscoveryPage())),
          icon: const Icon(Icons.travel_explore_rounded, color: emerald),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: section == 'matches' ? addMatch : addInterest,
      icon: const Icon(Icons.add),
      label: Text(section == 'matches' ? 'Add match' : 'Add interest'),
    ),
    body: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 10), child: SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: 'matches', label: Text('Match calendar'), icon: Icon(Icons.calendar_month_outlined)),
          ButtonSegment(value: 'interests', label: Text('User interests'), icon: Icon(Icons.favorite_border_rounded)),
        ],
        selected: {section},
        onSelectionChanged: (v) => setState(() => section = v.first),
      )),
      if (section == 'matches')
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const FixtureDiscoveryPage()),
              ),
              icon: const Icon(Icons.travel_explore_rounded),
              label: const Text('Find fixtures for saved teams & leagues'),
            ),
          ),
        ),
      if (section == 'matches')
        Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: TextField(
          controller: search,
          decoration: const InputDecoration(hintText: 'Search teams, sport or competition', prefixIcon: Icon(Icons.search)),
        )),
      Expanded(child: section == 'matches'
        ? FutureBuilder<List<Map<String, Object?>>>(future: matches, builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
            if (snap.hasError) return const EmptyState(title: 'Could not load matches', subtitle: 'Please try again.');
            final rows = snap.data ?? [];
            if (rows.isEmpty) return const EmptyState(title: 'No matches saved', subtitle: 'Use the fixture finder above to search saved favourites, or add a match manually.');
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
              itemCount: rows.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final row = rows[i];
                final date = DateTime.tryParse(row['start_at'] as String? ?? '')?.toLocal();
                return Card(child: ListTile(
                  leading: const CircleAvatar(backgroundColor: Color(0xFF183B36), child: Icon(Icons.sports, color: emerald)),
                  title: Text('${row['home_team']} vs ${row['away_team']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('${row['sport']} · ${row['competition']}\n${date?.toString().substring(0, 16) ?? ''} · ${row['status']}'),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) async {
                      if (v == 'delete') {
                        await AppDatabase.instance.deleteMatch(row['id'] as int);
                      } else {
                        await AppDatabase.instance.updateMatchStatus(row['id'] as int, v);
                      }
                      await MatchNotificationService.rescheduleAllUpcoming();
                      if (mounted) setState(load);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'Upcoming', child: Text('Mark upcoming')),
                      PopupMenuItem(value: 'Live', child: Text('Mark live')),
                      PopupMenuItem(value: 'Finished', child: Text('Mark finished')),
                      PopupMenuItem(value: 'Cancelled', child: Text('Mark cancelled')),
                      PopupMenuDivider(),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ));
              },
            );
          })
        : FutureBuilder<List<Map<String, Object?>>>(future: interests, builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
            if (snap.hasError) return const EmptyState(title: 'Could not load interests', subtitle: 'Please try again.');
            final rows = snap.data ?? [];
            if (rows.isEmpty) return const EmptyState(title: 'No sports interests saved', subtitle: 'Add a user’s favourite sports, teams and competitions.');
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
              itemCount: rows.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final row = rows[i];
                return Card(child: ListTile(
                  title: Text(row['user_name'] as String, style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('Sports: ${row['sports']}\nTeams: ${row['teams']}\nCompetitions: ${row['competitions']}'),
                  isThreeLine: true,
                  trailing: IconButton(tooltip: 'Edit interests', icon: const Icon(Icons.edit_outlined, color: emerald), onPressed: () async {
                    final users = await AppDatabase.instance.getUsers();
                    if (!context.mounted) return;
                    final saved = await showDialog<bool>(context: context, builder: (_) => SportsInterestDialog(users: users, existing: row));
                    if (saved == true && mounted) setState(load);
                  }),
                ));
              },
            );
          })),
    ]),
  );
}

class MatchDialog extends StatefulWidget {
  const MatchDialog({super.key, this.initialHomeTeam = '', this.initialAwayTeam = '', this.sourceUrl = '', this.notes = ''});
  final String initialHomeTeam, initialAwayTeam, sourceUrl, notes;
  @override
  State<MatchDialog> createState() => _MatchDialogState();
}
class _MatchDialogState extends State<MatchDialog> {
  final form = GlobalKey<FormState>();
  final competition = TextEditingController();
  final home = TextEditingController();
  final away = TextEditingController();
  final source = TextEditingController();
  final notes = TextEditingController();
  String sport = 'Cricket';
  String status = 'Upcoming';
  DateTime date = DateTime.now();
  TimeOfDay time = TimeOfDay.now();
  bool saving = false;
  @override
  void initState() {
    super.initState();
    home.text = widget.initialHomeTeam;
    away.text = widget.initialAwayTeam;
    source.text = widget.sourceUrl;
    notes.text = widget.notes;
  }
  @override
  void dispose() { competition.dispose(); home.dispose(); away.dispose(); source.dispose(); notes.dispose(); super.dispose(); }
  Future<void> chooseDate() async {
    final value = await AppDatePicker.show(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (value != null) setState(() => date = value);
  }
  Future<void> chooseTime() async {
    final value = await AppTimePicker.show(context: context, initialTime: time);
    if (value != null) setState(() => time = value);
  }
  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      await AppDatabase.instance.addMatch(
        sport: sport, competition: competition.text, homeTeam: home.text,
        awayTeam: away.text,
        startAt: DateTime(date.year, date.month, date.day, time.hour, time.minute),
        status: status, sourceUrl: source.text, notes: notes.text,
      );
      await MatchNotificationService.rescheduleAllUpcoming();
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) setState(() => saving = false);
    }
  }
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add match'),
    content: SizedBox(width: 420, child: Form(key: form, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      AppDropdownField<String>(
        initialValue: sport,
        decoration: const InputDecoration(labelText: 'Sport'),
        items: const ['Cricket', 'Football', 'Kabaddi', 'Tennis', 'Badminton', 'Esports'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (v) => setState(() => sport = v ?? 'Cricket'),
      ),
      const SizedBox(height: 10),
      TextFormField(controller: home, decoration: const InputDecoration(labelText: 'Home / first team'), validator: (v) => v == null || v.trim().isEmpty ? 'Enter a team' : null),
      const SizedBox(height: 10),
      TextFormField(controller: away, decoration: const InputDecoration(labelText: 'Away / second team'), validator: (v) => v == null || v.trim().isEmpty ? 'Enter a team' : null),
      const SizedBox(height: 10),
      TextField(controller: competition, decoration: const InputDecoration(labelText: 'League / competition')),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: OutlinedButton.icon(onPressed: chooseDate, icon: const Icon(Icons.calendar_today), label: Text('${date.day}/${date.month}/${date.year}'))),
        const SizedBox(width: 8),
        Expanded(child: OutlinedButton.icon(onPressed: chooseTime, icon: const Icon(Icons.schedule), label: Text(time.format(context)))),
      ]),
      const SizedBox(height: 10),
      AppDropdownField<String>(
        initialValue: status,
        decoration: const InputDecoration(labelText: 'Status'),
        items: const ['Upcoming', 'Live', 'Finished', 'Cancelled'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (v) => setState(() => status = v ?? 'Upcoming'),
      ),
      const SizedBox(height: 10),
      TextField(controller: source, decoration: const InputDecoration(labelText: 'Fixture source URL (optional)')),
      const SizedBox(height: 10),
      TextField(controller: notes, decoration: const InputDecoration(labelText: 'Notes (optional)')),
    ])))),
    actions: [
      TextButton(onPressed: saving ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
      FilledButton(onPressed: saving ? null : save, child: const Text('Save match')),
    ],
  );
}

class SportsInterestDialog extends StatefulWidget {
  const SportsInterestDialog({super.key, required this.users, this.existing});
  final List<Map<String, Object?>> users;
  final Map<String, Object?>? existing;

  @override
  State<SportsInterestDialog> createState() => _SportsInterestDialogState();
}

class _SportsInterestDialogState extends State<SportsInterestDialog> {
  final sports = TextEditingController();
  final teams = TextEditingController();
  final players = TextEditingController();
  final competitions = TextEditingController();
  final notes = TextEditingController();
  int? userId;
  bool alerts = false;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final row = widget.existing;
    if (row != null) {
      userId = row['user_id'] as int?;
      sports.text = row['sports'] as String? ?? '';
      teams.text = row['teams'] as String? ?? '';
      players.text = row['players'] as String? ?? '';
      competitions.text = row['competitions'] as String? ?? '';
      notes.text = row['notes'] as String? ?? '';
      alerts = (row['match_alerts'] as num? ?? 0) == 1;
    }
  }

  @override
  void dispose() {
    sports.dispose();
    teams.dispose();
    players.dispose();
    competitions.dispose();
    notes.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (userId == null) return;
    setState(() => saving = true);
    try {
      await AppDatabase.instance.saveSportsInterest(
        userId: userId!,
        sports: sports.text,
        teams: teams.text,
        players: players.text,
        competitions: competitions.text,
        notes: notes.text,
        matchAlerts: alerts,
      );
      await MatchNotificationService.rescheduleAllUpcoming();
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Save sports interests' : 'Edit sports interests'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppDropdownField<int>(
                initialValue: userId,
                decoration: const InputDecoration(labelText: 'Registered user'),
                items: widget.users.map((user) {
                  return DropdownMenuItem<int>(
                    value: user['id'] as int,
                    child: Text(user['name'] as String),
                  );
                }).toList(),
                onChanged: saving || widget.existing != null ? null : (value) => setState(() => userId = value),
              ),
              const SizedBox(height: 10),
              TextField(controller: sports, decoration: const InputDecoration(labelText: 'Sports (e.g. Cricket, Football)')),
              const SizedBox(height: 10),
              TextField(controller: teams, decoration: const InputDecoration(labelText: 'Favourite teams')),
              const SizedBox(height: 10),
              TextField(controller: players, decoration: const InputDecoration(labelText: 'Favourite players')),
              const SizedBox(height: 10),
              TextField(controller: competitions, decoration: const InputDecoration(labelText: 'Leagues / competitions')),
              const SizedBox(height: 10),
              TextField(controller: notes, decoration: const InputDecoration(labelText: 'Notes')),
              SwitchListTile(
                value: alerts,
                onChanged: saving ? null : (value) => setState(() => alerts = value),
                title: const Text('Match alerts opted in'),
                contentPadding: EdgeInsets.zero,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: saving || userId == null ? null : save,
          child: Text(saving ? 'Saving…' : widget.existing == null ? 'Save interests' : 'Update interests'),
        ),
      ],
    );
  }
}

class BackupRestorePage extends StatefulWidget {
  const BackupRestorePage({super.key});
  @override
  State<BackupRestorePage> createState() => _BackupRestorePageState();
}

class _BackupRestorePageState extends State<BackupRestorePage> {
  bool busy = false;
  String status = 'Backups contain your users, DP, bonuses, prospects, contacts and issue history. Keep a copy somewhere safe.';

  Future<void> exportBackup() async {
    setState(() { busy = true; status = 'Preparing backup…'; });
    try {
      final path = await AppDatabase.instance.createBackupFile();
      await SharePlus.instance.share(ShareParams(files: [XFile(path)], text: 'User Hub database backup'));
      if (mounted) setState(() => status = 'Backup prepared. Choose a safe destination in the share sheet.');
    } catch (_) {
      if (mounted) setState(() => status = 'Could not create the backup. Please try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> restoreBackup() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['db', 'sqlite', 'sqlite3'],
      allowMultiple: false,
    );
    if (picked == null || picked.files.single.path == null || !mounted) return;
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Restore this backup?'),
      content: const Text('The current local database will be replaced. A rollback copy is kept during the restore, but export your current data first if you may need it.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Restore backup')),
      ],
    ));
    if (confirmed != true || !mounted) return;
    setState(() { busy = true; status = 'Checking and restoring backup…'; });
    try {
      await AppDatabase.instance.restoreBackupFile(picked.files.single.path!);
      // Rebuild local reminders against the restored match and interest data.
      await MatchNotificationService.rescheduleAllUpcoming();
      if (mounted) setState(() => status = 'Backup restored successfully. Your saved records and eligible match reminders are refreshed.');
    } catch (e) {
      if (mounted) setState(() => status = 'Restore failed: ${e.toString()}');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> runIntegrityCheck() async {
    setState(() { busy = true; status = 'Checking database integrity…'; });
    try {
      final valid = await AppDatabase.instance.checkIntegrity();
      if (mounted) setState(() => status = valid ? 'Database integrity check passed.' : 'Database integrity check reported a problem. Create a backup before making changes.');
    } catch (_) {
      if (mounted) setState(() => status = 'Could not complete the integrity check.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Backup & restore')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.shield_outlined, color: emerald),
            const SizedBox(width: 12),
            Expanded(child: Text(status, style: const TextStyle(color: muted, height: 1.4))),
          ],
        ))),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: busy ? null : exportBackup,
          icon: const Icon(Icons.upload_file_rounded),
          label: const Text('Export database backup'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: busy ? null : restoreBackup,
          icon: const Icon(Icons.restore_rounded),
          label: const Text('Restore from backup file'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: busy ? null : runIntegrityCheck,
          icon: const Icon(Icons.fact_check_outlined),
          label: const Text('Check database integrity'),
        ),
        if (busy) ...[
          const SizedBox(height: 18),
          const Center(child: CircularProgressIndicator()),
        ],
      ],
    ),
  );
}

class AuditHistoryPage extends StatelessWidget {
  const AuditHistoryPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Audit history')),
    body: FutureBuilder<List<Map<String, Object?>>>(
      future: AppDatabase.instance.getAuditLog(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snap.hasError) return const EmptyState(title: 'Could not load audit history', subtitle: 'Please try again.');
        final rows = snap.data ?? [];
        if (rows.isEmpty) return const EmptyState(title: 'No changes recorded', subtitle: 'Deleted DP and bonus records will be listed here.');
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: rows.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final row = rows[index];
            final date = DateTime.tryParse(row['created_at'] as String? ?? '');
            return Card(child: ListTile(
              leading: const CircleAvatar(backgroundColor: Color(0xFF3A2A20), child: Icon(Icons.delete_outline_rounded, color: Color(0xFFFFC36B))),
              title: Text('${row['action']} ${row['entity_type']}', style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${row['details']}\n${date?.toLocal().toString().substring(0, 16) ?? ''}'),
              isThreeLine: true,
            ));
          },
        );
      },
    ),
  );
}

class ArchivedUsersPage extends StatefulWidget {
  const ArchivedUsersPage({super.key});
  @override
  State<ArchivedUsersPage> createState() => _ArchivedUsersPageState();
}

class _ArchivedUsersPageState extends State<ArchivedUsersPage> {
  late Future<List<Map<String, Object?>>> users;
  @override
  void initState() { super.initState(); load(); }
  void load() { users = AppDatabase.instance.getArchivedUsers(); }
  Future<void> restore(Map<String, Object?> user) async {
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Restore user?'),
      content: Text('Restore ${user['name']} to the active users list?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Restore')),
      ],
    ));
    if (confirmed == true) {
      try {
        await AppDatabase.instance.restoreUser(user['id'] as int);
        if (mounted) setState(load);
      } on DatabaseException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.isUniqueConstraintError() ? 'Another active profile already uses this phone number.' : 'Could not restore this user.'),
        ));
      }
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Archived users')),
    body: FutureBuilder<List<Map<String, Object?>>>(
      future: users,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snap.hasError) return const EmptyState(title: 'Could not load archived users', subtitle: 'Please try again.');
        final rows = snap.data ?? [];
        if (rows.isEmpty) return const EmptyState(title: 'No archived users', subtitle: 'Profiles you archive will appear here and can be restored.');
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: rows.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final user = rows[index];
            return Card(child: ListTile(
              title: Text(user['name'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${user['phone']} · Lifetime DP: ${user['lifetime_dp']}'),
              trailing: TextButton.icon(onPressed: () => restore(user), icon: const Icon(Icons.unarchive_outlined), label: const Text('Restore')),
            ));
          },
        );
      },
    ),
  );
}

class BonusPage extends StatefulWidget{
  const BonusPage({super.key,required this.onChanged});final VoidCallback onChanged;
  @override State<BonusPage> createState()=>_BonusPageState();
}
class _BonusPageState extends State<BonusPage>{
  String filter='Newest';late Future<List<Object?>> data;
  @override void initState(){super.initState();load();}
  void load(){final n=DateTime.now();data=Future.wait<Object?>([AppDatabase.instance.getBonusEntries(),AppDatabase.instance.todayBonusTotal(),AppDatabase.instance.monthBonusTotal(),AppDatabase.instance.getReportTotals(DateTime(n.year,n.month),DateTime(n.year,n.month+1)),QuizDatabase.instance.getQuizBonusEntries()]);}
  @override Widget build(BuildContext context)=>FutureBuilder<List<Object?>>(future:data,builder:(context,snap){
    final rows=<Map<String,Object?>>[...(snap.data?[0] as List<Map<String,Object?>>? ?? const []),...(snap.data?[4] as List<Map<String,Object?>>? ?? const [])],today=(snap.data?[1] as num?)?.toDouble()??0,month=(snap.data?[2] as num?)?.toDouble()??0,totals=snap.data?[3] as Map<String,num>?;
    final todayKey=DateTime.now().toIso8601String().substring(0,10),monthKey=todayKey.substring(0,7);
    rows.sort((a,b)=>(b['entry_date'] as String? ?? '').compareTo(a['entry_date'] as String? ?? ''));
    final shown=rows.where((r){final d=r['entry_date'] as String? ?? '';if(filter=='Today')return d==todayKey;if(filter=='Month')return d.startsWith(monthKey);return true;}).toList();
    return ColoredBox(color:bg,child:ListView(padding:const EdgeInsets.fromLTRB(20,12,20,110),children:[
      Row(children:[const Expanded(child:Text('Bonuses',maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:24,fontWeight:FontWeight.w800,color:Color(0xFF18202B)))),FilledButton.icon(onPressed:()async{final ok=await showDialog<bool>(context:context,builder:(_)=>const BonusEntryDialog());if(ok==true&&mounted){load();widget.onChanged();}},icon:const Icon(Icons.add,size:18),label:const Text('Record'))]),
      const SizedBox(height:16),
      Row(children:[
        Expanded(child:_DesignMetricCard(label:'Today',value:'${today.toStringAsFixed(today%1==0?0:2)} coins',foot:'Daily bonus total',icon:Icons.card_giftcard,tint:const Color(0xFFE8F7EF),iconColor:const Color(0xFF238653))),
        const SizedBox(width:12),
        Expanded(child:_DesignMetricCard(label:'This Month',value:'${month.toStringAsFixed(month%1==0?0:2)} coins',foot:'${totals?['bonus_count']??0} records',icon:Icons.calendar_month,tint:const Color(0xFFFFE6D9),iconColor:emerald)),
      ]),
      const SizedBox(height:18),
      Wrap(spacing:8,children:['Newest','Today','Month'].map((v)=>ChoiceChip(label:Text(v),selected:filter==v,onSelected:(_)=>setState(()=>filter=v),selectedColor:emerald,labelStyle:TextStyle(color:filter==v?Colors.white:const Color(0xFF58616E),fontWeight:FontWeight.w700))).toList()),
      const SizedBox(height:12),
      if(snap.connectionState==ConnectionState.waiting)const Center(child:Padding(padding:EdgeInsets.all(24),child:CircularProgressIndicator()))
      else if(shown.isEmpty)const EmptyState(title:'No bonus records',subtitle:'Bonus entries will appear here when added.')
      else ...shown.map((r){
        final amount=(r['amount'] as num?)?.toDouble()??0,date=DateTime.tryParse(r['created_at'] as String? ?? r['entry_date'] as String? ?? '')?.toLocal(),ago=date==null?(r['entry_date'] as String? ?? ''):_timeSinceContact(date.toIso8601String());
        return Card(margin:const EdgeInsets.only(bottom:9),child:ListTile(
          leading:const CircleAvatar(backgroundColor:Color(0xFFE8F7EF),child:Icon(Icons.card_giftcard,color:Color(0xFF238653))),
          title:Text(r['user_name'] as String? ?? 'User',style:const TextStyle(fontWeight:FontWeight.w800,color:Color(0xFF18202B))),
          subtitle:Text('${r['reason'] as String? ?? 'Bonus'} · ${r['bonus_owner_type'] == 'Quiz participant' ? 'Quiz participant' : 'User'}',style:const TextStyle(color:muted)),
          trailing:Column(mainAxisAlignment:MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.end,children:[Text('${amount.toStringAsFixed(amount%1==0?0:2)} coins',style:const TextStyle(color:Color(0xFF238653),fontWeight:FontWeight.w800,fontSize:15)),Text(ago,style:const TextStyle(color:muted,fontSize:10))]),
        ));
      }),
    ]));
  });
}

class CustomerIssuesPage extends StatefulWidget {
  const CustomerIssuesPage({super.key});
  @override
  State<CustomerIssuesPage> createState() => _CustomerIssuesPageState();
}

class _CustomerIssuesPageState extends State<CustomerIssuesPage> {
  final search = TextEditingController();
  String filter = 'All';
  late Future<List<Map<String, Object?>>> issues;

  @override
  void initState() {
    super.initState();
    load();
    search.addListener(load);
  }

  void load() => setState(() {
    issues = AppDatabase.instance.getCustomerIssues(search: search.text, status: filter);
  });

  @override
  void dispose() {
    search.removeListener(load);
    search.dispose();
    super.dispose();
  }

  Future<void> addIssue() async {
    final users = await AppDatabase.instance.getUsers();
    if (!mounted) return;
    final saved = await showDialog<bool>(context: context, builder: (_) => CustomerIssueDialog(users: users));
    if (saved == true && mounted) load();
  }

  Future<void> updateIssue(Map<String, Object?> issue) async {
    final saved = await showDialog<bool>(context: context, builder: (_) => UpdateIssueDialog(issue: issue));
    if (saved == true && mounted) load();
  }

  Color priorityColor(String priority) {
    switch (priority) {
      case 'Urgent': return const Color(0xFFFF7777);
      case 'High': return const Color(0xFFFFC36B);
      case 'Low': return muted;
      default: return emerald;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Customer issues')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: addIssue,
      icon: const Icon(Icons.add),
      label: const Text('New issue'),
    ),
    body: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
        child: TextField(
          controller: search,
          decoration: const InputDecoration(hintText: 'Search issues or users', prefixIcon: Icon(Icons.search)),
        ),
      ),
      SizedBox(
        height: 46,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: ['All', 'Open', 'In Progress', 'Waiting for Customer', 'Resolved', 'Closed'].map((value) => Padding(
            padding: const EdgeInsets.only(right: 7),
            child: ChoiceChip(
              label: Text(value),
              selected: filter == value,
              onSelected: (_) => setState(() { filter = value; load(); }),
            ),
          )).toList(),
        ),
      ),
      const SizedBox(height: 8),
      Expanded(
        child: FutureBuilder<List<Map<String, Object?>>>(
          future: issues,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
            if (snap.hasError) return const EmptyState(title: 'Could not load issues', subtitle: 'Please reopen this page and try again.');
            final rows = snap.data ?? [];
            if (rows.isEmpty) {
              return EmptyState(
                title: search.text.isEmpty ? 'No issues recorded' : 'No matching issues',
                subtitle: 'Record customer complaints, questions or service requests and track them to resolution.',
                action: addIssue,
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              itemCount: rows.length,
              separatorBuilder: (_, __) => const SizedBox(height: 9),
              itemBuilder: (context, index) {
                final row = rows[index];
                final priority = row['priority'] as String? ?? 'Normal';
                final status = row['status'] as String? ?? 'Open';
                return Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => updateIssue(row),
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(child: Text(row['title'] as String, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                          Icon(Icons.circle, size: 9, color: priorityColor(priority)),
                          const SizedBox(width: 5),
                          Text(priority, style: TextStyle(color: priorityColor(priority), fontSize: 11, fontWeight: FontWeight.w700)),
                        ]),
                        const SizedBox(height: 7),
                        Text((row['user_name'] as String?) ?? 'General issue · no linked user', style: const TextStyle(color: muted, fontSize: 12)),
                        if ((row['description'] as String? ?? '').isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(row['description'] as String, maxLines: 3, overflow: TextOverflow.ellipsis),
                        ],
                        const SizedBox(height: 10),
                        Wrap(spacing: 7, runSpacing: 6, children: [
                          Chip(label: Text(status), visualDensity: VisualDensity.compact),
                          Chip(label: Text(row['category'] as String), visualDensity: VisualDensity.compact),
                        ]),
                        if ((row['resolution'] as String? ?? '').isNotEmpty)
                          Text('Resolution: ${row['resolution']}', style: const TextStyle(color: emerald, fontSize: 12)),
                        Align(alignment: Alignment.centerRight, child: Text('Tap to update', style: TextStyle(color: muted.withValues(alpha: .8), fontSize: 10))),
                      ]),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    ]),
  );
}

class CustomerIssueDialog extends StatefulWidget {
  const CustomerIssueDialog({super.key, required this.users});
  final List<Map<String, Object?>> users;
  @override
  State<CustomerIssueDialog> createState() => _CustomerIssueDialogState();
}

class _CustomerIssueDialogState extends State<CustomerIssueDialog> {
  final form = GlobalKey<FormState>();
  final title = TextEditingController();
  final description = TextEditingController();
  int? userId;
  String category = 'General';
  String priority = 'Normal';
  bool saving = false;

  @override
  void dispose() { title.dispose(); description.dispose(); super.dispose(); }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      await AppDatabase.instance.addCustomerIssue(
        userId: userId, title: title.text, category: category,
        description: description.text, priority: priority,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save issue: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('New customer issue'),
    content: SizedBox(width: 440, child: Form(key: form, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextFormField(controller: title, decoration: const InputDecoration(labelText: 'Issue title'), validator: (v) => v == null || v.trim().isEmpty ? 'Enter an issue title' : null),
      const SizedBox(height: 10),
      AppDropdownField<int?>(
        initialValue: userId,
        decoration: const InputDecoration(labelText: 'Link to registered user (optional)'),
        items: [
          const DropdownMenuItem<int?>(value: null, child: Text('No linked user')),
          ...widget.users.map((u) => DropdownMenuItem<int?>(value: u['id'] as int, child: Text('${u['name']} · ${u['phone']}'))),
        ],
        onChanged: (v) => setState(() => userId = v),
      ),
      const SizedBox(height: 10),
      AppDropdownField<String>(
        initialValue: category,
        decoration: const InputDecoration(labelText: 'Category'),
        items: const ['General', 'Payment', 'Account', 'Technical', 'Bonus', 'Complaint', 'Other'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (v) => setState(() => category = v ?? 'General'),
      ),
      const SizedBox(height: 10),
      AppDropdownField<String>(
        initialValue: priority,
        decoration: const InputDecoration(labelText: 'Priority'),
        items: const ['Low', 'Normal', 'High', 'Urgent'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (v) => setState(() => priority = v ?? 'Normal'),
      ),
      const SizedBox(height: 10),
      TextFormField(controller: description, maxLines: 4, decoration: const InputDecoration(labelText: 'Description / customer message')),
    ])))),
    actions: [
      TextButton(onPressed: saving ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
      FilledButton(onPressed: saving ? null : save, child: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Save issue')),
    ],
  );
}

class UpdateIssueDialog extends StatefulWidget {
  const UpdateIssueDialog({super.key, required this.issue});
  final Map<String, Object?> issue;
  @override
  State<UpdateIssueDialog> createState() => _UpdateIssueDialogState();
}

class _UpdateIssueDialogState extends State<UpdateIssueDialog> {
  final resolution = TextEditingController();
  late String status;
  late String priority;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    status = widget.issue['status'] as String? ?? 'Open';
    priority = widget.issue['priority'] as String? ?? 'Normal';
    resolution.text = widget.issue['resolution'] as String? ?? '';
  }

  @override
  void dispose() { resolution.dispose(); super.dispose(); }

  Future<void> save() async {
    setState(() => saving = true);
    try {
      await AppDatabase.instance.updateCustomerIssue(
        id: widget.issue['id'] as int, status: status,
        priority: priority, resolution: resolution.text,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not update issue: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Update issue'),
    content: SizedBox(width: 420, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(widget.issue['title'] as String, style: const TextStyle(fontWeight: FontWeight.w800)),
      const SizedBox(height: 12),
      AppDropdownField<String>(
        initialValue: status,
        decoration: const InputDecoration(labelText: 'Progress status'),
        items: const ['Open', 'In Progress', 'Waiting for Customer', 'Resolved', 'Closed'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (v) => setState(() => status = v ?? 'Open'),
      ),
      const SizedBox(height: 10),
      AppDropdownField<String>(
        initialValue: priority,
        decoration: const InputDecoration(labelText: 'Priority'),
        items: const ['Low', 'Normal', 'High', 'Urgent'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (v) => setState(() => priority = v ?? 'Normal'),
      ),
      const SizedBox(height: 10),
      TextField(controller: resolution, maxLines: 4, decoration: const InputDecoration(labelText: 'Resolution / update notes')),
    ]))),
    actions: [
      TextButton(onPressed: saving ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
      FilledButton(onPressed: saving ? null : save, child: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Save update')),
    ],
  );
}

class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({super.key, required this.icon, required this.title, required this.subtitle});
  final IconData icon; final String title; final String subtitle;
  @override
  Widget build(BuildContext context) => Center(child: Padding(
    padding: const EdgeInsets.all(28),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.widgets_outlined, size: 0),
      Icon(icon, size: 42, color: emerald),
      const SizedBox(height: 16),
      Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: muted, height: 1.5)),
    ]),
  ));
}
class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {super.key, this.trailing, this.onTrailingTap});
  final String title; final String? trailing; final VoidCallback? onTrailingTap;
  @override Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
    Text(title, style: Theme.of(context).textTheme.titleLarge),
    if (trailing != null) TextButton(onPressed: onTrailingTap, child: Text(trailing!, style: const TextStyle(color: muted, fontSize: 12))),
  ]);
}

class MetricCard extends StatelessWidget {
  const MetricCard({super.key, required this.label, required this.value, required this.icon, this.dotColor = emerald, this.amberValue = false});
  final String label, value; final IconData icon; final Color dotColor; final bool amberValue;
  @override Widget build(BuildContext context) {
    final numeric = double.tryParse(value.replaceAll(',', ''));
    return Card(child: Padding(padding: const EdgeInsets.fromLTRB(16, 15, 14, 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Container(width: 8, height: 8, decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle)), const SizedBox(width: 8), Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: muted))) ]),
      const SizedBox(height: 14),
      if (numeric != null) AnimatedNumberText(value: numeric, style: GoogleFonts.spaceGrotesk(fontSize: 29, fontWeight: FontWeight.w700, color: amberValue ? amber : const Color(0xFF18202B), letterSpacing: 0))
      else Text(value, style: GoogleFonts.spaceGrotesk(fontSize: 29, fontWeight: FontWeight.w700)),
    ])));
  }
}
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, required this.subtitle, this.action, this.icon, this.compact = false});
  final String title, subtitle; final VoidCallback? action; final IconData? icon; final bool compact;
  @override Widget build(BuildContext context) {
    final illustration = icon ?? (
      title.toLowerCase().contains('dp') ? Icons.account_balance_wallet_rounded :
      title.toLowerCase().contains('bonus') ? Icons.card_giftcard_rounded :
      title.toLowerCase().contains('contact') ? Icons.chat_bubble_rounded :
      title.toLowerCase().contains('match') ? Icons.sports_soccer_rounded :
      title.toLowerCase().contains('issue') ? Icons.support_agent_rounded :
      title.toLowerCase().contains('prospect') ? Icons.person_search_rounded :
      title.toLowerCase().contains('profile') ? Icons.badge_rounded :
      title.toLowerCase().contains('caught') ? Icons.check_circle_rounded :
      title.toLowerCase().contains('report') ? Icons.insert_chart_rounded :
      title.toLowerCase().contains('transaction') ? Icons.receipt_long_rounded :
      title.toLowerCase().contains('match') ? Icons.calendar_month_rounded :
      title.toLowerCase().contains('interest') ? Icons.sports_rounded :
      title.toLowerCase().contains('change') ? Icons.history_rounded :
      title.toLowerCase().contains('archived') ? Icons.archive_rounded :
      title.toLowerCase().contains('follow-up') ? Icons.event_available_rounded : Icons.group_add_rounded
    );
    return Center(child: Padding(padding: EdgeInsets.all(compact ? 18 : 28), child: Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(width: compact ? 76 : 112, height: compact ? 76 : 112, child: Stack(alignment: Alignment.center, children: [
        Container(width: compact ? 76 : 112, height: compact ? 76 : 112, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: emerald.withValues(alpha: .13), width: 2))),
        Container(width: compact ? 58 : 82, height: compact ? 58 : 82, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: emerald.withValues(alpha: .28), width: 2))),
        Container(width: compact ? 38 : 52, height: compact ? 38 : 52, decoration: const BoxDecoration(color: Color(0xFF173126), shape: BoxShape.circle), child: Icon(illustration, size: compact ? 20 : 27, color: emerald)),
      ])),
      const SizedBox(height: 17),
      Text(title, textAlign: TextAlign.center, style: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.w700, fontSize: compact ? 16 : 20, color: const Color(0xFFE8F0EC))),
      const SizedBox(height: 7),
      ConstrainedBox(constraints: const BoxConstraints(maxWidth: 290), child: Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: muted, fontSize: 13, height: 1.5))),
      if (action != null) ...[const SizedBox(height: 20), FilledButton.icon(onPressed: action, icon: const Icon(Icons.add_rounded), label: Text(title.toLowerCase().contains('dp') ? 'Record first DP' : title.toLowerCase().contains('bonus') ? 'Add first bonus' : 'Get started'))],
    ])));
  }
}
