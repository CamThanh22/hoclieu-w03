FROM php:8.4-apache
RUN apt-get update && apt-get install -y --no-install-recommends git unzip libpq-dev && docker-php-ext-install -j2 pdo_mysql pdo_pgsql && a2enmod rewrite && rm -rf /var/lib/apt/lists/*
COPY --from=composer:2 /usr/bin/composer /usr/local/bin/composer
WORKDIR /var/www/html
ADD w03-release.tar.gz ./
RUN sed -i 's@DocumentRoot /var/www/html@DocumentRoot /var/www/html/public@' /etc/apache2/sites-available/000-default.conf && mkdir -p storage/framework/cache/data storage/framework/views storage/framework/sessions storage/logs bootstrap/cache && composer install --no-dev --prefer-dist --no-interaction --optimize-autoloader --no-plugins --no-scripts && chown -R www-data:www-data storage bootstrap/cache database
ENV APP_ENV=production APP_DEBUG=false LOG_CHANNEL=stderr SESSION_DRIVER=file SESSION_SECURE_COOKIE=true CACHE_STORE=file QUEUE_CONNECTION=sync
CMD ["sh","boot.sh"]

RUN echo '.card .add{display:grid;grid-template-columns:minmax(0,1fr);gap:10px;container-type:inline-size}.card .add select{width:100%;min-width:0;padding-inline:6px;font-size:clamp(13px,5.6cqi,15px);min-height:44px}.card .add+form{margin-top:10px}.card .add+form button{width:100%;display:block}.card .add button{width:100%}' >> public/style.css && sed -i 's|href="/style.css"|href="/style.css?v=cards2"|g' resources/views/market.blade.php

# W03 discussion feed and responsive checkout
RUN <<'W03BUILD'
set -e
cat >> public/style.css <<'W03END'

.wrap{width:100%;box-sizing:border-box}main.wrap>*{min-width:0;max-width:100%}.wrap :is(input,select,textarea,button,form,label,nav,.bar,.filters,.line,.shop,.hero>div){min-width:0;max-width:100%;box-sizing:border-box}.wrap :is(nav,.bar){flex-wrap:wrap}.wrap :is(.notice,.panel,.hero,.line,.filters){overflow-wrap:anywhere}.wrap textarea{resize:vertical}.wrap .hero:has(>.lunar-art){padding:clamp(20px,4vw,48px);border-radius:22px;border:1px solid var(--line);grid-template-columns:minmax(0,1fr);min-height:0}.hero:has(>.lunar-art) h1{font-size:clamp(32px,5vw,60px);margin:12px 0}.hero:has(>.lunar-art) p{margin:0;max-width:50ch}.hero>.lunar-art{pointer-events:none}
#gio .filters,#gio .line{display:grid;gap:12px;align-items:center;grid-template-columns:minmax(0,1fr) auto auto auto}#gio .filters{grid-template-columns:auto minmax(0,320px) auto;justify-content:start}#gio .shop{border-block-start:1px solid var(--line);margin-top:18px}#gio .line input[type=number]{width:80px}#gio form[action='/checkout']{grid-template-columns:minmax(0,2fr) repeat(2,minmax(0,1fr));align-items:end;border-top:1px solid var(--line);padding-top:18px}#gio form[action='/checkout'] label{display:grid;gap:6px}#gio form[action='/checkout'] :is(select,input){width:100%;height:46px}#gio form[action='/checkout'] button{grid-column:1/-1;justify-self:end}
#thaoluan{max-width:740px;margin:36px auto;display:grid;grid-template-columns:minmax(0,1fr);gap:16px;overflow-wrap:anywhere}#thaoluan h2{margin:0;font-size:clamp(22px,4vw,29px)}#thaoluan .panel{margin:0;box-shadow:0 4px 18px #102a4609}.who,.write,.actions,.comment{display:flex;align-items:center;gap:12px}.avatar{display:grid;place-items:center;background:var(--accent);color:var(--button-ink);width:42px;height:42px;border-radius:50%;flex:none;font-weight:750}.who time{display:block;color:var(--muted);font-size:13px}.write,.comment{align-items:flex-start}.write textarea,.write input,.bubble{border:1px solid var(--line);border-radius:20px;padding:11px 15px;flex:1;min-width:0;background:color-mix(in srgb,var(--accent) 6%,var(--surface));color:inherit}.publish{display:flex;justify-content:end;margin-top:12px}.message,.bubble p{white-space:pre-wrap}.bubble p{margin:3px 0}.actions{border-block:1px solid var(--line);padding:6px 0;margin:14px 0;gap:4px;flex-wrap:wrap}.actions>*{flex:1;text-align:center}.actions :is(button,a){display:block;width:100%;padding:9px 4px;background:transparent;color:inherit;text-decoration:none;font-weight:650;border:0;border-radius:10px}.actions :is(button:hover,a:hover,button[aria-pressed=true]){background:color-mix(in srgb,var(--accent) 13%,transparent);color:var(--accent)}.comment{margin:12px 0}.comment .avatar{width:34px;height:34px}.write button{border-radius:22px}.write input{width:0}.feed-item{scroll-margin-top:18px}
@media(max-width:800px){#gio .filters,#gio form[action='/checkout']{grid-template-columns:minmax(0,1fr)}#gio form[action='/checkout'] button{width:100%}#gio .shop .line{grid-template-columns:minmax(0,1fr) auto auto;gap:6px}#gio .shop label{grid-column:1/-1}#gio .shop button{padding-inline:9px}#gio .filters>*{width:100%}.wrap .line>*{max-width:100%}.wrap .bar,header .wrap.bar{height:auto;gap:10px}.wrap nav{gap:12px}.wrap .hero>.lunar-art{display:none}.wrap .panel{padding:14px}.write{gap:7px}.write .avatar{display:none}.wrap .filters{flex-wrap:wrap}.wrap .grid{grid-template-columns:repeat(auto-fit,minmax(min(100%,270px),1fr))}}
W03END
cat > resources/views/feed.blade.php <<'W03END'
<section id="thaoluan">
<h2>Thảo luận Toán rời rạc</h2>
<form method="post" action="/discussions" class="panel">@csrf
<div class="write"><span class="avatar" aria-hidden="true">{{ $account?'T':'?' }}</span><textarea name="body" aria-label="Tạo bài viết" placeholder="Bạn muốn hỏi gì hoặc chia sẻ bài giải nào?" minlength="5" maxlength="1000" required rows="2">{{ old('body') }}</textarea></div>
<div class="publish"><button>Đăng bài</button></div></form>
@php
$likes=DB::table('discussion_likes')->whereIn('discussion_id',$posts->pluck('id'))->get()->groupBy('discussion_id');
@endphp
@forelse ($posts as $post)
@php
$thread=$replies[$post->id]??[];
$hearts=$likes[$post->id]??collect();
$liked=$account && $hearts->contains('account_id',$account->id);
@endphp
<article class="panel feed-item" id="post-{{ $post->id }}">
<div class="who"><span class="avatar" aria-hidden="true">{{ $post->account_id?'T':'?' }}</span><div><strong>{{ $post->account_id?'Thành viên #'.$post->account_id:'Ẩn danh' }}</strong><time>{{ \Carbon\Carbon::parse($post->created_at,'UTC')->timezone('Asia/Ho_Chi_Minh')->format('H:i · d/m/Y') }}</time></div></div>
<p class="message">{{ $post->body }}</p>
<div class="actions">
@if($account)
<form method="post" action="/discussions/{{ $post->id }}/like">@csrf<button aria-pressed="{{ $liked?'true':'false' }}">{{ $liked?'♥ Đã thích':'♡ Thích' }} · {{ $hearts->count() }}</button></form>
@else
<a href="/account" title="Đăng nhập để thích">♡ Thích · {{ $hearts->count() }}</a>
@endif
<a href="#reply-{{ $post->id }}">Bình luận · {{ count($thread) }}</a>
</div>
@foreach ($thread as $reply)
<div class="comment"><span class="avatar" aria-hidden="true">T</span><div class="bubble"><strong>Thành viên #{{ $reply->account_id }}</strong><p>{{ $reply->body }}</p></div></div>
@endforeach
@if ($account)
<form class="write" method="post" action="/discussions/{{ $post->id }}/reply">@csrf
<input id="reply-{{ $post->id }}" name="body" aria-label="Viết bình luận" placeholder="Viết bình luận…" minlength="2" maxlength="1000" required><button>Gửi</button></form>
@else
<a id="reply-{{ $post->id }}" href="/account">Đăng nhập để bình luận</a>
@endif
</article>
@empty
<p class="muted">Chưa có bài thảo luận.</p>
@endforelse
</section>
W03END
cat > database/migrations/2026_12_13_000001_discussion_feed.php <<'W03END'
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\Schema;
return new class extends Migration {
 public function up(): void {
  if(!Schema::hasColumn('discussions','account_id')) Schema::table('discussions',function($t){$t->foreignId('account_id')->nullable()->constrained('accounts')->nullOnDelete();});
  Schema::create('discussion_likes',function($t){
   $t->foreignId('discussion_id')->constrained('discussions')->cascadeOnDelete();
   $t->foreignId('account_id')->constrained('accounts')->cascadeOnDelete();
   $t->primary(['discussion_id','account_id']);
  });
 }
 public function down(): void {
  Schema::dropIfExists('discussion_likes');
  Schema::table('discussions',fn($t)=>$t->dropConstrainedForeignId('account_id'));
 }
};
W03END
cat >> routes/web.php <<'W03END'

Route::post('/discussions/{id}/like',function(Request $request,int $id){
 $user=account($request);
 abort_unless($user,403);
 DB::transaction(function()use($id,$user){
  abort_unless(DB::table('discussions')->where('id',$id)->lockForUpdate()->first(),404);
  $key=['discussion_id'=>$id,'account_id'=>$user->id];
  if(!DB::table('discussion_likes')->where($key)->delete()) DB::table('discussion_likes')->insert($key);
 });
 return redirect('/#post-'.$id);
})->whereNumber('id');
W03END
sed -i '/^<section id="thaoluan"/,/^<\/section>/c@include('"'"'feed'"'"')' resources/views/market.blade.php && sed -i 's|href="/style.css[^"]*"|href="/style.css?v=feed3"|g' resources/views/*.blade.php && sed -i '/DB::table('"'"'discussions'"'"')->insert/s/insert(\[/insert(['"'"'account_id'"'"'=>account($request)?->id,/' routes/web.php && sed -i 's|redirect('"'"'/#thaoluan'"'"')|redirect('"'"'/#post-'"'"'.$id)|' routes/study.php && php -l routes/web.php && php -l routes/study.php && php -l database/migrations/2026_12_13_000001_discussion_feed.php
W03BUILD

RUN <<'W03LAYOUT'
set -e
cat >> public/style.css <<'W03END'

main.wrap>small{display:block;line-height:1.6;margin:4px 4px 16px;overflow-wrap:anywhere}
main.wrap .hero:has(.intro){border:1px solid var(--line);border-radius:24px;overflow:hidden;isolation:isolate}
main.wrap .hero .intro{box-sizing:border-box;min-width:0}
#gio .shop{padding:clamp(12px,1.65vw,22px);border:1px solid var(--line);border-radius:20px;background:color-mix(in srgb,var(--accent) 4%,var(--surface));margin:18px 0}
#gio .shop h3{margin:0 0 14px;line-height:1.45}#gio .shop .line{margin:10px 0;padding:12px 16px;border:1px solid var(--line);border-radius:14px;background:var(--surface);gap:12px}
#gio .shop .line label{line-height:1.55;padding:3px 0}#gio .shop p{margin:14px 3px 0;line-height:1.6}#gio .shop .line button[formnovalidate]{background:transparent;color:var(--ink);border:1px solid var(--line)}#gio .shop .line button[formnovalidate]:hover{background:color-mix(in srgb,#ed5570 16%,transparent)}
#gio .shop+.shop{margin-top:20px}#gio>p strong{font-size:1.12em}#gio form[action='/checkout'] label{gap:9px}#gio .filters label{padding-block:5px}.wrap .notice{border-radius:12px;line-height:1.6}.wrap .panel h2{line-height:1.32;margin:3px 0 16px}.wrap .panel{padding:clamp(16px,2vw,26px)}
#troly .reply{margin:18px 0 0;padding:16px;white-space:pre-line;border:1px solid var(--line);border-radius:15px;line-height:1.7;background:color-mix(in srgb,var(--accent) 5%,var(--surface))}#troly .samples{display:flex;gap:8px;flex-wrap:wrap;margin:12px 0 18px}#troly .samples button{color:var(--ink);background:transparent;border:1px solid var(--line);border-radius:20px;padding:7px 13px;font-size:14px}#troly .samples button:hover{border-color:var(--accent)}
@media(max-width:600px){main.wrap .hero:has(.intro){border-radius:18px}#gio.panel{padding:12px}#gio .shop{padding:10px}#gio .shop .line{padding:10px;gap:8px;grid-template-columns:minmax(0,1fr) auto auto}#gio .shop .line input[type=number]{width:100%;max-width:88px;padding:8px 4px}#gio .shop .line button{font-size:14px;padding:10px 8px}#gio .shop .line label{grid-column:1/-1}#gio .shop h3{margin:4px 3px 12px}}
@media(max-width:360px){#gio .shop .line{grid-template-columns:1fr 1fr}#gio .shop .line input[type=number]{grid-column:1/-1;max-width:100%}}
W03END
cat > resources/views/tutor.blade.php <<'W03END'
<section class="panel" id="troly"><h2>Trợ lý Toán rời rạc</h2>
@if ($account?->role === 'buyer' && config('study.key'))
<p class="muted">AI OpenAI · Câu hỏi sẽ được gửi đến OpenAI.</p>
<form class="add" action="/study/ask" method="post">@csrf
<label for="question">Bạn đang vướng ở bước nào?</label><textarea id="question" name="question" maxlength="800" rows="3" required></textarea><button>Hỏi trợ lý AI</button></form>
@if (session('study_answer'))<p class="reply" role="status">{{ session('study_answer') }}</p>@endif
@else
<p class="muted" id="engine">Tra cứu trên thiết bị · Chọn chủ đề hoặc nhập câu hỏi. Không dùng AI tạo sinh trong chế độ tra cứu.</p>
<div class="samples"><button type="button">Chia hết và bắc cầu</button><button type="button">Chỉnh hợp và tổ hợp</button><button type="button">Đường đi Euler</button><button type="button">Quy nạp</button></div>
<form class="add" id="localTutor"><label for="question">Bạn đang vướng ở bước nào?</label><textarea id="question" maxlength="800" rows="3" required placeholder="Vì sao quan hệ chia hết có tính bắc cầu?"></textarea><button id="askLocal" disabled>Tra cứu lời giải</button></form>
<div class="reply" role="status" id="answer" hidden></div>
<script src="/tutor-w03.js" defer></script>
@endif
</section>
W03END
cat > public/tutor-w03.js <<'W03END'
(()=>{
const by=id=>document.getElementById(id),q=by('question'),out=by('answer'),btn=by('askLocal'),form=by('localTutor');
const notes=[
['chia het|bac cau','Quan hệ chia hết có tính bắc cầu.\n1. Nếu a | b (b chia hết cho a), ta có b = ak với k nguyên.\n2. Nếu b | c thì c = bm với m nguyên.\n3. Thay b vào, c = a(km). Vì km nguyên nên a | c.\nVí dụ 2 | 6 và 6 | 18 nên 2 | 18.'],
['to hop|chinh hop|hoan vi','Hãy xét việc đổi thứ tự có tạo ra kết quả mới không. Với n phần tử phân biệt, chọn k phần tử không lặp.\n• Không xét thứ tự dùng C(n,k) = n! / (k!(n−k)!).\n• Có xét thứ tự dùng A(n,k) = n! / (n−k)!.\n• Xếp cả n phần tử có n! hoán vị.\nVí dụ chọn 2 trong 5 bạn có 10 cách, còn chọn lớp trưởng và lớp phó có 20 cách.'],
['euler','Với đồ thị vô hướng, bỏ các đỉnh cô lập rồi kiểm tra liên thông. Nếu có cạnh và phần còn lại liên thông, hãy đếm số đỉnh bậc lẻ.\n• 0 đỉnh lẻ có chu trình Euler.\n• 2 đỉnh lẻ có đường đi Euler mở từ đỉnh lẻ này đến đỉnh lẻ kia.\n• Nhiều hơn 2 thì không có đường đi qua mỗi cạnh đúng một lần.'],
['quy nap','Chứng minh 1 + … + n = n(n+1)/2 với n ≥ 1.\n1. Cơ sở n = 1 cho hai vế bằng 1.\n2. Giả sử công thức đúng với k ≥ 1.\n3. Thêm k+1 vào tổng, được k(k+1)/2 + (k+1) = (k+1)(k+2)/2. Đây là công thức tại k+1.'],
['phan xa|doi xung|tuong duong|quan he','Một quan hệ tương đương cần ba tính chất.\n• Phản xạ, mọi a đều có aRa.\n• Đối xứng, nếu aRb thì bRa.\n• Bắc cầu, nếu aRb và bRc thì aRc.\nVí dụ cùng số dư khi chia cho 3 là quan hệ tương đương.'],
['menh de|chan tri|keo theo|logic','Với n biến mệnh đề, bảng chân trị có 2ⁿ dòng. Liệt kê các tổ hợp đúng sai rồi tính từng biểu thức con. Mệnh đề P ⇒ Q tương đương ¬P ∨ Q, chỉ sai khi P đúng và Q sai.'],
['tap hop|giao hop|bao ham','Với hai tập hữu hạn, |A ∪ B| = |A| + |B| − |A ∩ B|. Phải trừ phần giao vì đã đếm hai lần. Ví dụ 12 bạn học C, 8 bạn học Java, 5 bạn học cả hai thì có 15 bạn học ít nhất một môn.'],
['do thi|bac dinh|cay khung','Trong đồ thị vô hướng, tổng bậc các đỉnh bằng hai lần số cạnh vì mỗi cạnh có hai đầu mút. Khuyên đóng góp 2 vào bậc. Ví dụ tam giác có tổng bậc 6 và 3 cạnh.'],
['dirichlet|chuong bo cau','Nếu phân n vật vào k hộp với k > 0 thì có ít nhất một hộp chứa từ ⌈n/k⌉ vật trở lên. Ví dụ 13 người và 12 tháng sinh thì có ít nhất 2 người cùng tháng sinh.']];
function lookup(s){const text=' '+s.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g,'').replace(/đ/g,'d').replace(/[^a-z0-9]+/g,' ')+' ';const hit=notes.find(([keys])=>keys.split('|').some(k=>text.includes(' '+k+' ')));return 'Tra cứu cục bộ · Kiến thức liên quan\n\n'+(hit?hit[1]:'Chưa có bài khớp. Hãy thử một chủ đề phía trên hoặc nhập từ khóa như tập hợp, logic, đồ thị, quan hệ hay Dirichlet.');}
let model=null;btn.disabled=false;
async function setup(){try{if(!window.LanguageModel||await LanguageModel.availability()!=='available')return;model=await LanguageModel.create({initialPrompts:[{role:'system',content:'Bạn là trợ giảng Toán rời rạc. Chỉ trả lời câu hỏi môn này bằng tiếng Việt, từng bước và ví dụ ngắn. Nếu không biết hãy nói rõ.'}]});by('engine').textContent='AI trên thiết bị · Câu hỏi được xử lý ngay trong trình duyệt.';btn.textContent='Hỏi trợ lý AI';}catch{}}setup();
form.onsubmit=async e=>{e.preventDefault();const s=q.value.trim();if(!s)return;out.hidden=false;btn.disabled=true;out.textContent='Đang tìm lời giải…';try{out.textContent=model?'AI trên thiết bị · Hãy kiểm tra lại kết quả.\n\n'+await model.prompt(s):lookup(s);}catch{out.textContent=lookup(s);}finally{btn.disabled=false;}};
document.querySelectorAll('#troly .samples button').forEach(b=>b.onclick=()=>{if(btn.disabled)return;q.value=b.textContent;form.requestSubmit();});
})();
W03END
sed -i '/^<section class="panel" id="troly"/,/^<\/section>/c@include('"'"'tutor'"'"')' resources/views/study.blade.php
sed -i 's|style.css?v=feed3|style.css?v=frame4|g' resources/views/*.blade.php
grep -q "@include('tutor')" resources/views/study.blade.php
W03LAYOUT
