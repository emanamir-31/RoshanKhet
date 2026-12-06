import 'package:flutter/material.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Validation/input_validators.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Network/MandiService.dart';
import '../../Core/Widgets/AppCard.dart';
import '../../Core/Widgets/AppLoader.dart';
import '../../Core/Widgets/AppErrorState.dart';

class MandiMarketDetailScreen extends StatefulWidget {
  final Map<String, dynamic> market;
  const MandiMarketDetailScreen({super.key, required this.market});
  @override
  State<MandiMarketDetailScreen> createState() => _MandiMarketDetailScreenState();
}

class _MandiMarketDetailScreenState extends State<MandiMarketDetailScreen> {
  Map<String, dynamic>? _data; String? _error;
  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try { final data=await MandiService().getMarketHistory(widget.market['public_id']); if(mounted)setState(() => _data=data); }
    catch(e) { if(mounted)setState(() => _error=InputValidators.apiError(e)); }
  }
  @override Widget build(BuildContext context) {
    final current=widget.market; final history=(_data?['history'] as List? ?? []).reversed.toList();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background,title: Text(current['market_name'] ?? context.l10n('Mandi History', 'منڈی کی تاریخ'))),
      body:_error!=null?AppErrorState(message:_error!,onRetry:_load):_data==null?const AppLoader():ListView(
        padding:const EdgeInsets.all(16),children:[
          AppCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('${context.l10n('Wheat', 'گندم')} — ${current['market_name']}',style:const TextStyle(fontSize:17,fontWeight:FontWeight.bold)),
            const SizedBox(height:12),
            Text(context.money(current['latest_price']),style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold,color:AppColors.accentDark)),
            const SizedBox(height:8),
            if(current['min_price'] != null) Text(context.l10n('Min: ${context.money(current['min_price'])}', 'کم از کم: ${context.money(current['min_price'])}')),
            if(current['max_price'] != null) Text(context.l10n('Max: ${context.money(current['max_price'])}', 'زیادہ سے زیادہ: ${context.money(current['max_price'])}')),
            if(current['fqp'] != null) Text(context.l10n('FQP: ${context.money(current['fqp'])}', 'اوسط معیار (FQP): ${context.money(current['fqp'])}')),
            Text(context.l10n('Latest reported: ${current['price_date']}', 'آخری رپورٹ شدہ تاریخ: ${current['price_date']}')),
            const SizedBox(height:6),Text(context.l10n('Source: AMIS', 'ماخذ: AMIS'),style:const TextStyle(color:AppColors.textSecondary)),
          ])),
          const SizedBox(height:18),Text(context.l10n('Price History', 'قیمتوں کی تاریخ'),style:const TextStyle(fontSize:16,fontWeight:FontWeight.bold)),const SizedBox(height:8),
          if(history.isEmpty) Text(context.l10n('No historical observations available.', 'کوئی پرانے ریکارڈ دستیاب نہیں ہیں۔'),style:const TextStyle(color:AppColors.textSecondary))
          else AppCard(child:Column(children:[
            for(final row in history) Padding(padding:const EdgeInsets.symmetric(vertical:8),child:Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[Text(row['price_date']?.toString() ?? ''),Text(context.money(row['latest_price']),style:const TextStyle(fontWeight:FontWeight.w600))])),
          ])),
        ],
      ),
    );
  }
}
