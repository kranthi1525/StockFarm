<?php
require __DIR__.'/../includes/auth.php';
require_once __DIR__.'/../../services/settlement_service.php';
try {
    checkPost();
    $id=recordId($_POST['id']??null);
    $decision=(string)($_POST['decision']??'');
    $remarks=trim((string)($_POST['remarks']??''));
    $ref=strtoupper(trim((string)($_POST['transfer_reference']??'')));
    if(!in_array($decision,['approve','reject','paid'],true)) throw new RuntimeException('Invalid action.');
    if($decision!=='paid' && (strlen($remarks)<3 || strlen($remarks)>500)) throw new RuntimeException('Enter 3–500 characters of remarks.');
    if($decision==='paid' && !preg_match('/^DEMO-[A-Z0-9-]{4,90}$/D',$ref)) throw new RuntimeException('Use a unique DEMO- transfer reference.');
    $conn->begin_transaction();
    try {
        $owner=one($conn,'SELECT farmer_id FROM farmer_settlements WHERE id=?',[$id]);
        if(!$owner) throw new RuntimeException('Request not found.');
        settlementLock($conn,(int)$owner['farmer_id']);
        $r=one($conn,'SELECT * FROM farmer_settlements WHERE id=? FOR UPDATE',[$id]);
        if(!$r || $r['payout_mode']!=='test') throw new RuntimeException('Only demo settlements are supported.');
        if($decision==='approve' || $decision==='paid') {
            $w=settlementWallet($conn,(int)$r['farmer_id']);
            if((int)$w['eligible_earnings_paise'] < (int)$w['settled_amount_paise']+(int)$w['locked_amount_paise']) throw new RuntimeException('Earnings no longer cover outstanding settlements. Reconcile before proceeding.');
        }
        if($decision==='approve' && $r['status']==='pending') {
            settlementQuery($conn,"UPDATE farmer_settlements SET status='approved',reviewed_by=?,reviewed_at=NOW(),review_remarks=? WHERE id=?",[(int)$admin['id'],$remarks,$id]);
        } elseif($decision==='reject' && in_array($r['status'],['pending','approved'],true)) {
            settlementQuery($conn,"UPDATE farmer_settlements SET status='rejected',reviewed_by=?,reviewed_at=NOW(),review_remarks=? WHERE id=?",[(int)$admin['id'],$remarks,$id]);
        } elseif($decision==='paid' && $r['status']==='approved') {
            settlementQuery($conn,"UPDATE farmer_settlements SET status='paid',paid_by=?,paid_at=NOW(),transfer_reference=? WHERE id=?",[(int)$admin['id'],$ref,$id]);
        } else throw new RuntimeException('Invalid status transition. Refresh and try again.');
        $conn->commit();
    } catch(Throwable $e){$conn->rollback();throw $e;}
    flash('Demo settlement updated successfully. No money was transferred.');
} catch(Throwable $e){flash(fail($e),true);}
go('pages/settlements.php');
