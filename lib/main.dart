import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const WeddingExpenseApp());
}

const bg = Color(0xFF13151B);
const panel = Color(0xFF1C1F28);
const gold = Color(0xFFE5C158);
const green = Color(0xFF28C76F);
const red = Color(0xFFEA5455);

class PaymentEntry {
  final String id;
  final double amount;
  final String date;
  final String time;
  final String note;
  PaymentEntry({required this.id, required this.amount, required this.date,
    this.time = '', this.note = ''});
  Map<String, dynamic> toJson() => {'id': id, 'amount': amount, 'date': date, 'time': time, 'note': note};
  factory PaymentEntry.fromJson(Map<String, dynamic> j) => PaymentEntry(
    id: '${j['id'] ?? DateTime.now().microsecondsSinceEpoch}',
    amount: (j['amount'] as num?)?.toDouble() ?? 0,
    date: '${j['date'] ?? ''}', time: '${j['time'] ?? ''}', note: '${j['note'] ?? ''}');
}

class VendorBooking {
  final String id, name, category, phone, notes;
  final double bookedAmount;
  final List<PaymentEntry> payments;
  VendorBooking({required this.id, required this.name, required this.category,
    this.phone = '', required this.bookedAmount, this.notes = '', this.payments = const []});
  double get paid => payments.fold(0, (s, p) => s + p.amount);
  double get pending => (bookedAmount - paid).clamp(0, double.infinity).toDouble();
  int get percent => bookedAmount <= 0 ? 100 : ((paid / bookedAmount) * 100).round().clamp(0, 100).toInt();
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'category': category, 'phone': phone,
    'bookedAmount': bookedAmount, 'notes': notes, 'payments': payments.map((p) => p.toJson()).toList()};
  factory VendorBooking.fromJson(Map<String, dynamic> j) => VendorBooking(
    id: '${j['id'] ?? DateTime.now().microsecondsSinceEpoch}', name: '${j['name'] ?? ''}',
    category: '${j['category'] ?? 'Other'}', phone: '${j['phone'] ?? ''}',
    bookedAmount: (j['bookedAmount'] as num?)?.toDouble() ?? 0, notes: '${j['notes'] ?? ''}',
    payments: (j['payments'] as List? ?? []).map((e) => PaymentEntry.fromJson(Map<String,dynamic>.from(e))).toList());
}

class WeddingExpenseApp extends StatelessWidget {
  const WeddingExpenseApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Wedding Expense Manager', debugShowCheckedModeBanner: false,
    theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: bg, cardColor: panel,
      colorScheme: const ColorScheme.dark(primary: gold, secondary: green, surface: panel, error: red),
      appBarTheme: const AppBarTheme(backgroundColor: bg, elevation: 0),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder())),
    home: const HomeScreen());
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const storageKey = 'wedding_expense_flutter_v1';
  final money = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
  final categories = ['Venue & Catering','Decoration & Tent','Photography & Video','Pandit & Rituals',
    'Jewellery & Clothes','Makeup & Mehendi','Travel & Stay','Music & DJ','Gifts & Cards','Water Supplier','Waiters','Custom'];
  List<VendorBooking> vendors = [];
  String subtitle = '14 February 2027 · Track every booking, payment and final expense';
  bool loading = true;

  @override void initState() { super.initState(); load(); }
  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(storageKey);
    if (raw != null) {
      try {
        final j = jsonDecode(raw) as Map<String,dynamic>;
        subtitle = '${j['subtitle'] ?? subtitle}';
        vendors = (j['vendors'] as List? ?? []).map((e) => VendorBooking.fromJson(Map<String,dynamic>.from(e))).toList();
      } catch (_) {}
    }
    if (mounted) setState(() => loading = false);
  }
  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(storageKey, jsonEncode({'subtitle': subtitle, 'vendors': vendors.map((v) => v.toJson()).toList()}));
  }
  double get booked => vendors.fold(0, (s,v)=>s+v.bookedAmount);
  double get paid => vendors.fold(0, (s,v)=>s+v.paid);
  double get pending => vendors.fold(0, (s,v)=>s+v.pending);
  int get transactions => vendors.fold(0,(s,v)=>s+v.payments.length);
  void refreshSave() { setState(() {}); save(); }

  Future<void> editVendor([VendorBooking? old]) async {
    final name = TextEditingController(text: old?.name ?? '');
    final phone = TextEditingController(text: old?.phone ?? '');
    final amount = TextEditingController(text: old == null ? '' : old.bookedAmount.toStringAsFixed(0));
    final advance = TextEditingController();
    final notes = TextEditingController(text: old?.notes ?? '');
    final custom = TextEditingController();
    String cat = old?.category ?? categories.first;
    if (!categories.contains(cat)) { custom.text = cat; cat = 'Custom'; }
    await showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: panel,
      builder: (ctx) => StatefulBuilder(builder: (ctx, modalSet) => Padding(
        padding: EdgeInsets.fromLTRB(18,18,18,MediaQuery.of(ctx).viewInsets.bottom+20),
        child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(old == null ? 'Add Vendor / Booking' : 'Edit Vendor', style: const TextStyle(fontSize:20,fontWeight:FontWeight.bold)),
          const SizedBox(height:14),
          TextField(controller:name,decoration:const InputDecoration(labelText:'Vendor Name *')),
          const SizedBox(height:10),
          DropdownButtonFormField<String>(value:cat, dropdownColor:panel, decoration:const InputDecoration(labelText:'Category'),
            items:categories.map((c)=>DropdownMenuItem(value:c,child:Text(c))).toList(), onChanged:(v){if(v!=null)modalSet(()=>cat=v);}),
          if(cat=='Custom') ...[const SizedBox(height:10),TextField(controller:custom,decoration:const InputDecoration(labelText:'Custom category'))],
          const SizedBox(height:10), TextField(controller:phone,keyboardType:TextInputType.phone,decoration:const InputDecoration(labelText:'Phone number')),
          const SizedBox(height:10), TextField(controller:amount,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Total agreed / booked amount (₹) *')),
          if(old==null) ...[const SizedBox(height:10),TextField(controller:advance,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Advance paid now (₹) — optional'))],
          const SizedBox(height:10),TextField(controller:notes,maxLines:2,decoration:const InputDecoration(labelText:'Arrangements / Notes')),
          const SizedBox(height:16),FilledButton(style:FilledButton.styleFrom(backgroundColor:gold,foregroundColor:Colors.black),
            onPressed:(){
              final n=name.text.trim(), a=double.tryParse(amount.text.trim())??0;
              if(n.isEmpty||a<=0){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Enter vendor name and a valid agreed amount')));return;}
              final category=cat=='Custom'?(custom.text.trim().isEmpty?'Custom':custom.text.trim()):cat;
              if(old==null){
                final adv=double.tryParse(advance.text.trim())??0;
                final ps=<PaymentEntry>[];
                if(adv>0){final now=DateTime.now();ps.add(PaymentEntry(id:now.microsecondsSinceEpoch.toString(),amount:adv,
                  date:DateFormat('dd MMM yyyy').format(now),time:DateFormat('hh:mm a').format(now),note:'Initial Advance'));}
                vendors.add(VendorBooking(id:DateTime.now().microsecondsSinceEpoch.toString(),name:n,category:category,
                  phone:phone.text.trim(),bookedAmount:a,notes:notes.text.trim(),payments:ps));
              } else {
                final i=vendors.indexWhere((v)=>v.id==old.id);
                if(i>=0) vendors[i]=VendorBooking(id:old.id,name:n,category:category,phone:phone.text.trim(),
                  bookedAmount:a,notes:notes.text.trim(),payments:old.payments);
              }
              refreshSave(); Navigator.pop(ctx);
            }, child:Text(old==null?'Save Vendor':'Update Vendor'))
        ]))));
  }

  Future<void> addPayment(VendorBooking v) async {
    final amount=TextEditingController(), note=TextEditingController();
    DateTime date=DateTime.now(); TimeOfDay time=TimeOfDay.now();
    await showDialog(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,dialogSet)=>AlertDialog(
      backgroundColor:panel, title:Text('Add Payment · ${v.name}'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:amount,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:'Amount paid (₹)',helperText:'Pending: ${money.format(v.pending)}')),
        const SizedBox(height:12),
        ListTile(contentPadding:EdgeInsets.zero,title:const Text('Payment date'),subtitle:Text(DateFormat('dd MMM yyyy').format(date)),
          trailing:const Icon(Icons.calendar_month),onTap:()async{final d=await showDatePicker(context:ctx,initialDate:date,firstDate:DateTime(2020),lastDate:DateTime(2035));if(d!=null)dialogSet(()=>date=d);}),
        ListTile(contentPadding:EdgeInsets.zero,title:const Text('Payment time'),subtitle:Text(time.format(ctx)),
          trailing:const Icon(Icons.access_time),onTap:()async{final t=await showTimePicker(context:ctx,initialTime:time);if(t!=null)dialogSet(()=>time=t);}),
        TextField(controller:note,decoration:const InputDecoration(labelText:'Payment note (UPI / Cash / Cheque)')),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
        FilledButton(style:FilledButton.styleFrom(backgroundColor:green,foregroundColor:Colors.black),onPressed:(){
          final a=double.tryParse(amount.text.trim())??0;if(a<=0)return;
          final i=vendors.indexWhere((x)=>x.id==v.id);
          if(i>=0){final now=DateTime.now();final dt=DateTime(date.year,date.month,date.day,time.hour,time.minute);
            final ps=[...vendors[i].payments,PaymentEntry(id:now.microsecondsSinceEpoch.toString(),amount:a,
              date:DateFormat('dd MMM yyyy').format(dt),time:DateFormat('hh:mm a').format(dt),note:note.text.trim())];
            final x=vendors[i];vendors[i]=VendorBooking(id:x.id,name:x.name,category:x.category,phone:x.phone,
              bookedAmount:x.bookedAmount,notes:x.notes,payments:ps);}
          refreshSave();Navigator.pop(ctx);
        },child:const Text('Record Payment'))]
    )));
  }

  Future<void> history(VendorBooking v) async {
    await showModalBottomSheet(context:context,backgroundColor:panel,isScrollControlled:true,
      builder:(ctx)=>StatefulBuilder(builder:(ctx,sheetSet){
        final x=vendors.firstWhere((z)=>z.id==v.id,orElse:()=>v);
        return SafeArea(child:Padding(padding:const EdgeInsets.all(18),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text('Payments · ${x.name}',style:const TextStyle(fontSize:19,fontWeight:FontWeight.bold)),
          const SizedBox(height:10),
          if(x.payments.isEmpty) const Padding(padding:EdgeInsets.all(20),child:Text('No payments recorded yet',textAlign:TextAlign.center))
          else ...x.payments.map((p)=>ListTile(contentPadding:EdgeInsets.zero,title:Text(money.format(p.amount),style:const TextStyle(color:green,fontWeight:FontWeight.bold)),
            subtitle:Text('${p.date}${p.time.isEmpty?'':' · ${p.time}'}${p.note.isEmpty?'':' · ${p.note}'}'),
            trailing:IconButton(icon:const Icon(Icons.delete_outline,color:red),onPressed:(){
              final i=vendors.indexWhere((z)=>z.id==v.id);if(i>=0){final old=vendors[i];vendors[i]=VendorBooking(id:old.id,name:old.name,
                category:old.category,phone:old.phone,bookedAmount:old.bookedAmount,notes:old.notes,
                payments:old.payments.where((q)=>q.id!=p.id).toList());}
              refreshSave();sheetSet((){});
            })))
        ]))));
      }));
  }

  Future<void> deleteVendor(VendorBooking v) async {
    final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(backgroundColor:panel,title:const Text('Delete vendor?'),
      content:Text('Delete ${v.name} and all its payment records?'),actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        TextButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete',style:TextStyle(color:red))) ]));
    if(yes==true){vendors.removeWhere((x)=>x.id==v.id);refreshSave();}
  }

  Future<void> backupRestore() async {
    final ctrl=TextEditingController();
    final backup=jsonEncode({'subtitle':subtitle,'vendors':vendors.map((v)=>v.toJson()).toList()});
    await showDialog(context:context,builder:(ctx)=>AlertDialog(backgroundColor:panel,title:const Text('Backup & Restore'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        FilledButton.icon(style:FilledButton.styleFrom(backgroundColor:gold,foregroundColor:Colors.black),onPressed:(){
          Clipboard.setData(ClipboardData(text:backup));
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Backup copied. Save it somewhere safe.')));
        },icon:const Icon(Icons.copy),label:const Text('Copy backup JSON')),
        const SizedBox(height:14),const Text('Restore: paste a previously copied backup JSON below.'),
        const SizedBox(height:8),TextField(controller:ctrl,maxLines:5,decoration:const InputDecoration(hintText:'Paste backup JSON here'))
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Close')),
        FilledButton(onPressed:(){
          try{final j=jsonDecode(ctrl.text.trim()) as Map<String,dynamic>;
            vendors=(j['vendors'] as List? ?? []).map((e)=>VendorBooking.fromJson(Map<String,dynamic>.from(e))).toList();
            subtitle='${j['subtitle']??subtitle}';refreshSave();Navigator.pop(ctx);
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Backup restored')));
          }catch(_){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Invalid backup JSON')));}
        },child:const Text('Restore'))]
    ));
  }

  Widget summary(String label,String value,String hint,Color color)=>Container(padding:const EdgeInsets.all(13),
    decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(14),border:Border.all(color:const Color(0xFF2B3040))),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(label,style:const TextStyle(color:Colors.grey,fontSize:11)),const SizedBox(height:6),
      Text(value,style:TextStyle(color:color,fontWeight:FontWeight.bold,fontSize:18)),const SizedBox(height:3),
      Text(hint,style:const TextStyle(color:Colors.grey,fontSize:10))
    ]));

  @override Widget build(BuildContext context)=>Scaffold(
    floatingActionButton:FloatingActionButton.extended(backgroundColor:gold,foregroundColor:Colors.black,onPressed:()=>editVendor(),icon:const Icon(Icons.add),label:const Text('Add vendor')),
    body:SafeArea(child:loading?const Center(child:CircularProgressIndicator()):ListView(padding:const EdgeInsets.all(16),children:[
      Row(children:[const Text('💍 ',style:TextStyle(fontSize:25)),const Expanded(child:Text('Wedding Expense Manager',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold))),
        IconButton(onPressed:()async{final c=TextEditingController(text:subtitle);await showDialog(context:context,builder:(ctx)=>AlertDialog(backgroundColor:panel,title:const Text('Wedding note'),
          content:TextField(controller:c,maxLines:2),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
            TextButton(onPressed:(){subtitle=c.text.trim();refreshSave();Navigator.pop(ctx);},child:const Text('Save'))]));},icon:const Icon(Icons.edit))]),
      Text(subtitle,style:const TextStyle(color:Colors.grey,fontSize:13)),const SizedBox(height:16),
      Row(children:[Expanded(child:summary('Total booked',money.format(booked),'Vendor commitments',Colors.white)),const SizedBox(width:10),
        Expanded(child:summary('Total paid',money.format(paid),'Recorded payments',green))]),
      const SizedBox(height:10),Row(children:[Expanded(child:summary('Pending to pay',money.format(pending),'Remaining balances',gold)),
        const SizedBox(width:10),Expanded(child:summary('Payments', '$transactions','Transactions',Colors.white))]),
      const SizedBox(height:22),const Text('Vendors & bookings',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),const SizedBox(height:10),
      if(vendors.isEmpty)Container(padding:const EdgeInsets.all(24),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(14)),
        child:const Text('No vendors yet. Tap Add vendor to start tracking.',textAlign:TextAlign.center,style:TextStyle(color:Colors.grey))),
      ...vendors.map((v)=>Container(margin:const EdgeInsets.only(bottom:13),padding:const EdgeInsets.all(14),
        decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(14),border:Border.all(color:const Color(0xFF2B3040))),
        child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(v.name,style:const TextStyle(fontSize:17,fontWeight:FontWeight.bold)),
            Text('${v.category}${v.phone.isEmpty?'':' · ${v.phone}'}',style:const TextStyle(color:gold,fontSize:12))
          ])),Text('${v.percent}% paid',style:const TextStyle(color:gold))]),
          if(v.notes.isNotEmpty)Padding(padding:const EdgeInsets.only(top:8),child:Text(v.notes,style:const TextStyle(color:Colors.white70))),
          const SizedBox(height:12),InkWell(onTap:()=>history(v),child:Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
            _amount('Booked',money.format(v.bookedAmount),Colors.white),_amount('Paid',money.format(v.paid),green),_amount('Pending',money.format(v.pending),gold)])),
          const SizedBox(height:10),ClipRRect(borderRadius:BorderRadius.circular(8),child:LinearProgressIndicator(value:v.percent/100,minHeight:6,backgroundColor:const Color(0xFF303442),color:gold)),
          const SizedBox(height:10),Row(children:[
            Expanded(child:FilledButton(style:FilledButton.styleFrom(backgroundColor:gold,foregroundColor:Colors.black),onPressed:()=>addPayment(v),child:const Text('+ Payment'))),
            const SizedBox(width:6),OutlinedButton(onPressed:()=>editVendor(v),child:const Text('Edit')),
            IconButton(onPressed:()=>deleteVendor(v),icon:const Icon(Icons.delete_outline,color:red))
          ])
        ]))),
      const SizedBox(height:10),OutlinedButton.icon(onPressed:backupRestore,icon:const Icon(Icons.backup_outlined),label:const Text('Backup / Restore JSON')),
      const SizedBox(height:80)
    ])));
  Widget _amount(String label,String value,Color color)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(label,style:const TextStyle(color:Colors.grey,fontSize:11)),Text(value,style:TextStyle(color:color,fontWeight:FontWeight.bold))
  ]);
}
