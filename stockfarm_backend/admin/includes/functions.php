<?php
function h($v){return htmlspecialchars((string)$v,ENT_QUOTES|ENT_SUBSTITUTE,'UTF-8');}
function rows($conn,$sql,$args=[]){$s=$conn->prepare($sql);$s->execute($args);return $s->get_result()->fetch_all(MYSQLI_ASSOC);}
function one($conn,$sql,$args=[]){return rows($conn,$sql,$args)[0]??null;}
function url($path='index.php'){global $base;return $base.'/'.$path;}
function go($path){header('Location: '.url($path));exit;}
function csrf(){echo '<input type="hidden" name="csrf" value="'.h($_SESSION['csrf']).'">';}
function checkPost(){if($_SERVER['REQUEST_METHOD']!=='POST'||!hash_equals($_SESSION['csrf'],(string)($_POST['csrf']??'')))throw new RuntimeException('Invalid form request.');}
function label($s){return ucwords(str_replace('_',' ',$s));}
function val($k,$v){return $v===null?'—':(str_ends_with($k,'_paise')?'₹'.number_format($v/100,2):(string)$v);}
function cell($k,$v){$s=h(val($k,$v));return str_contains($k,'status')?'<span class="status '.h($v).'">'.h(label((string)$v)).'</span>':$s;}
function fail($e){error_log((string)$e);return $e instanceof mysqli_sql_exception?'Database operation failed. Check server log.':$e->getMessage();}
function flash($s,$error=false){$_SESSION['flash']=[$s,$error];}
function recordId($v){$i=filter_var($v,FILTER_VALIDATE_INT,['options'=>['min_range'=>1]]);if(!$i)throw new RuntimeException('Invalid record ID.');return $i;}
function details($r){echo '<div class="details">';foreach($r as $k=>$v){if(in_array($k,['password_hash','token_hash','otp_hash','file_path','image_path','profile_image','open_farmer_id'],true))continue;echo '<div><small>'.h(label($k)).'</small><div>'.cell($k,$v).'</div></div>';}echo '</div>';}
function gallery($kind,$id){global $conn,$attachments;[$t,$fk,$path,$mime]=$attachments[$kind];$rr=rows($conn,"SELECT * FROM `$t` WHERE `$fk`=? ORDER BY id DESC",[$id]);echo '<div class="gallery">';foreach($rr as $r){if(empty($r[$path]))continue;$u=url('actions/view_document.php?kind='.$kind.'&id='.$r['id']);echo '<article>';if(str_starts_with($r[$mime]??'','image/'))echo '<a target="_blank" rel="noopener" href="'.h($u).'"><img loading="lazy" src="'.h($u).'" alt="Evidence photograph"></a>';else echo '<div class="pdf">PDF / document</div>';echo '<div class="attachment"><strong>'.h(label($r['document_type']??$r['title']??$r['original_name']??'Evidence')).'</strong>';if(isset($r['description']))echo '<p>'.h($r['description']).'</p>';echo '<a target="_blank" rel="noopener" href="'.h($u).'">Open full file ↗</a></div></article>';}if(!$rr)echo '<p>No attachments available.</p>';echo '</div>';}
