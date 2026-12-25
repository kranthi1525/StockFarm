<?php
function api($path,$body=null,$token=null){
 $ch=curl_init(API_BASE.$path); $headers=['Accept: application/json'];
 if($token) $headers[]='Authorization: Bearer '.$token;
 if($body!==null){$headers[]='Content-Type: application/json';curl_setopt($ch,CURLOPT_POSTFIELDS,json_encode($body));}
 curl_setopt_array($ch,[CURLOPT_RETURNTRANSFER=>true,CURLOPT_HTTPHEADER=>$headers,CURLOPT_CONNECTTIMEOUT=>5,CURLOPT_TIMEOUT=>45,CURLOPT_FOLLOWLOCATION=>false]);
 $raw=curl_exec($ch);$code=curl_getinfo($ch,CURLINFO_HTTP_CODE);curl_close($ch);$r=json_decode((string)$raw,true);
 if(!is_array($r)||$code>=400||empty($r['success'])) throw new RuntimeException($r['message']??"API unavailable ($code): $path");return $r['data']??[];
}
