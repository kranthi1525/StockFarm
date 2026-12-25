<?php
require __DIR__.'/../includes/auth.php';
require_once __DIR__.'/../../services/settlement_service.php';
$section='settlements';$title='Farmer settlements';
$status=(string)($_GET['status']??'all');
if(!in_array($status,['all','pending','approved','rejected','paid'],true))$status='all';
$page=max(1,min(100000,(int)($_GET['page']??1)));$offset=($page-1)*50;
$where=$status==='all'?'':' AND s.status=?';$args=$status==='all'?[]:[$status];
$requests=rows($conn,"SELECT s.*,u.full_name FROM farmer_settlements s JOIN users u ON u.id=s.farmer_id WHERE s.payout_mode='test' $where ORDER BY s.id DESC LIMIT 51 OFFSET $offset",$args);
$more=count($requests)>50;$requests=array_slice($requests,0,50);
$totals=rows($conn,"SELECT status,COUNT(*) n,SUM(amount_paise) amount FROM farmer_settlements WHERE payout_mode='test' GROUP BY status");
require __DIR__.'/../includes/header.php';
?>
<p class="notice">DEMO ONLY. Do not send real money or enter real bank details. Marking paid simulates a transfer.</p>
<section class="panel"><h2>Settlement overview</h2><div class="details"><?php foreach($totals as $t):?><div><small><?=h(label($t['status']))?> (<?=h($t['n'])?>)</small><strong><?=h(val('amount_paise',$t['amount']))?></strong></div><?php endforeach;?></div></section>
<section class="panel"><h2>Withdrawal requests</h2><form method="get"><label>Status <select name="status"><?php foreach(['all','pending','approved','rejected','paid'] as $s):?><option value="<?=h($s)?>" <?=$s===$status?'selected':''?>><?=h(label($s))?></option><?php endforeach;?></select></label> <button type="submit">Filter</button></form></section>
<?php foreach($requests as $r):?>
<section class="panel"><h2>#<?=h($r['id'])?> · <?=h($r['full_name'])?> · <?=h(val('amount_paise',$r['amount_paise']))?></h2>
<?php details(array_intersect_key($r,array_flip(['farmer_id','status','created_at','account_holder_snapshot','bank_name_snapshot','account_number_snapshot','ifsc_snapshot','reviewed_by','reviewed_at','review_remarks','paid_by','paid_at','transfer_reference'])));?>
<?php if(in_array($r['status'],['pending','approved'],true)):?>
<form method="post" action="<?=h(url('actions/settlement.php'))?>"><?php csrf();?><input type="hidden" name="id" value="<?=h($r['id'])?>"><label>Review remarks <textarea name="remarks" required minlength="3" maxlength="500"></textarea></label><?php if($r['status']==='pending'):?><button name="decision" value="approve">Approve</button><?php endif;?> <button name="decision" value="reject">Reject / unlock (no transfer made)</button></form>
<?php if($r['status']==='approved'):?><form method="post" action="<?=h(url('actions/settlement.php'))?>"><?php csrf();?><input type="hidden" name="id" value="<?=h($r['id'])?>"><label>Simulated transfer reference <input name="transfer_reference" placeholder="DEMO-0001" required maxlength="95" pattern="DEMO-[A-Za-z0-9-]{4,90}"></label> <button name="decision" value="paid">Mark demo paid</button></form><?php endif;?>
<?php endif;?></section><?php endforeach;?>
<?php if(!$requests):?><p>No matching requests.</p><?php endif;?>
<p><?php if($page>1):?><a href="?status=<?=h($status)?>&amp;page=<?=$page-1?>">Previous</a> <?php endif;?>Page <?=$page?> <?php if($more):?><a href="?status=<?=h($status)?>&amp;page=<?=$page+1?>">Next</a><?php endif;?></p>
<section class="panel scroll"><h2>Farmer earnings overview (latest 100 farmers)</h2><table><thead><tr><th>Farmer</th><th>Pending</th><th>Eligible</th><th>Locked</th><th>Paid</th><th>Available</th></tr></thead><tbody><?php foreach(rows($conn,"SELECT id,full_name FROM users WHERE role='farmer' ORDER BY id DESC LIMIT 100") as $f):$e=settlementWallet($conn,(int)$f['id']);?><tr><td><?=h($f['full_name'])?></td><?php foreach(['pending_earnings_paise','eligible_earnings_paise','locked_amount_paise','settled_amount_paise','available_balance_paise'] as $k):?><td><?=h(val($k,$e[$k]??null))?></td><?php endforeach;?></tr><?php endforeach;?></tbody></table></section>
<?php require __DIR__.'/../includes/footer.php';?>
