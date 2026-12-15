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

RUN <<'W03DOCK'
set -e
cat >> public/style.css <<'W03END'

#hlDock{position:fixed;bottom:max(18px,env(safe-area-inset-bottom));right:16px;z-index:1000;display:flex;align-items:flex-end;gap:12px;pointer-events:none}#hlDock>*{pointer-events:auto}#hlDock [hidden]{display:none!important}.hlRail{display:grid;gap:10px}.hlRail button{border-radius:50%;width:52px;height:52px;display:grid;place-items:center;padding:0;background:var(--surface);color:var(--accent);border:1px solid var(--line);box-shadow:0 4px 18px #03152336}.hlRail button:last-child,.hlRail button[aria-expanded=true]{background:var(--accent);color:var(--button-ink)}.hlRail button:hover{transform:translateY(-2px)}#hlPanel{width:min(408px,calc(100vw - 100px));height:min(570px,calc(100dvh - 48px));border-radius:20px;border:1px solid var(--line);background:var(--surface);box-shadow:0 10px 42px #03152344;overflow:hidden;display:flex;flex-direction:column}.hlTop{display:flex;align-items:center;border-bottom:1px solid var(--line);padding:9px 12px 9px 18px;gap:4px}.hlTop strong{flex:1}.hlTop button,.hlTop a{display:grid;place-items:center;background:transparent;color:var(--accent);padding:0;width:34px;height:34px;font-size:23px;cursor:pointer}#hlFrames{flex:1;min-height:0}#hlFrames iframe{display:block;width:100%;height:100%;border:none}.mini header,.mini #hlDock,.mini #thaoluan h2,.mini #troly h2{display:none!important}html.mini main.wrap{padding:12px;margin:0;width:100%}.mini #thaoluan,.mini #troly{margin:0}.mini #thaoluan .panel,.mini #troly.panel{padding:12px}.mini .actions{font-size:14px}.mini .actions button{font-size:14px}.hlTabs{display:flex;gap:8px;flex-wrap:wrap;margin:16px 0}.hlTabs a{padding:10px 16px;border-radius:24px;border:1px solid var(--line)}.hlTabs a.active{background:var(--accent);color:var(--button-ink)}.hlUpdate{display:flex;align-items:center;justify-content:space-between;gap:12px;flex-wrap:wrap}.hlUpdate strong{color:var(--accent)}main.wrap{padding-bottom:140px}#hlRec{margin:28px 0}.hlPage{max-width:760px;margin:auto}.hlPage #thaoluan{margin:0 auto}header .bar nav{display:flex;flex-wrap:wrap;gap:16px}
@media(max-width:720px){#hlDock{right:10px;bottom:12px;flex-direction:column;gap:8px}.hlRail{display:flex}.hlRail button{height:44px;width:44px}#hlPanel{width:calc(100vw - 20px);height:min(570px,calc(100dvh - 84px))}header .bar nav{gap:8px 14px;font-size:14px}main.wrap{padding-bottom:90px}}
W03END
cat > public/hl-dock.js <<'W03END'
(()=>{
const id=s=>document.getElementById(s),box=id('hlPanel'),buttons=[...document.querySelectorAll('[data-chat]')];let current;
function minimize(){box.hidden=true;buttons.forEach(b=>b.setAttribute('aria-expanded','false'));current?.focus({preventScroll:true})}
id('hlMin').onclick=minimize;id('hlClose').onclick=()=>{id('frame-'+current.dataset.chat)?.remove();minimize()};
buttons.forEach(b=>b.onclick=()=>{if(current===b&&!box.hidden)return minimize();current=b;let key=b.dataset.chat,title=b.getAttribute('aria-label');buttons.forEach(t=>t.setAttribute('aria-expanded',String(t===b)));id('hlTitle').textContent=title;id('hlOpen').href='/'+key;let f=id('frame-'+key);if(!f){f=document.createElement('iframe');f.id='frame-'+key;f.title=title;f.src='/'+key;id('hlFrames').append(f)}for(const el of id('hlFrames').children)el.hidden=el!==f;box.hidden=false});
window.addEventListener('keydown',e=>{if(e.key==='Escape'&&!box.hidden)minimize()});
if(location.pathname==='/'&&location.hash==='#thaoluan')buttons[0].click();if(location.pathname==='/'&&location.hash==='#gio')location.replace('/cart');
})();
W03END
cat > resources/views/hlnav.blade.php <<'W03END'
<header><div class="wrap bar"><a class="brand" href="/">Học Liệu<span>.</span></a><nav><a href="/#hoclieu">Cửa hàng</a><a href="/study">Góc học tập</a><a href="/cart">Giỏ hàng @if(array_sum(session('cart',[])))({{ array_sum(session('cart',[])) }})@endif</a><a href="/notifications">Thông báo</a><a href="/account">{{ $account ? 'Tài khoản' : 'Đăng nhập' }}</a></nav>@include('partials.theme')</div></header>
W03END
cat > resources/views/hldock.blade.php <<'W03END'
<aside id="hlDock" aria-label="Trao đổi và học tập">
<div id="hlPanel" hidden><div class="hlTop"><strong id="hlTitle"></strong><a id="hlOpen" aria-label="Mở trang riêng" title="Mở trang riêng">↗</a><button type="button" aria-label="Thu nhỏ" id="hlMin">−</button><button type="button" aria-label="Đóng" id="hlClose">×</button></div><div id="hlFrames"></div></div>
<div class="hlRail"><button type="button" data-chat="discussion" aria-label="Thảo luận" title="Thảo luận" aria-expanded="false"><svg width="25" height="25" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M21 11a9 9 0 0 1-9 9 10 10 0 0 1-4-.9L3 21l1.5-5A9 9 0 1 1 21 11Z"/><path d="M7 10h10M7 14h6"/></svg></button><button type="button" data-chat="assistant" aria-label="Trợ lý" title="Trợ lý" aria-expanded="false"><svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M10 3Q11 12 19 13Q11 14 10 22Q9 14 1 13Q9 12 10 3ZM19 1v8M15 5h8"/></svg></button></div></aside>
<script src="/hl-dock.js" defer></script>
W03END
cat > resources/views/hlinbox.blade.php <<'W03END'
<h1>Thông báo</h1>
<nav class="hlTabs"><a class="{{ request()->boolean('saved')?'':'active' }}" href="/notifications">Cập nhật</a><a class="{{ request()->boolean('saved')?'active':'' }}" href="/notifications?saved=1">♡ Yêu thích ({{ count($favorites) }})</a></nav>
@if(!$account)
<section class="panel"><a href="/account">Đăng nhập để xem thông báo và sản phẩm yêu thích</a></section>
@elseif(request()->boolean('saved'))
@php
$products=$products->only($favorites);
@endphp
@if($products->isEmpty())
<p class="panel">Bạn chưa lưu sản phẩm nào. <a href="/#hoclieu">Xem học liệu</a></p>
@else
@include('hlcards')
@endif
@else
@php
$states=['paid'=>'Đã thanh toán','pending'=>'Chờ thanh toán','cancelled'=>'Đã hủy','placed_demo'=>'Chờ đóng gói','packing'=>'Đang đóng gói','shipped'=>'Đã gửi','delivered'=>'Đã giao'];
$updates=DB::table('shop_orders as s')->join('orders as o','o.id','=','s.order_id')->where('o.account_id',$account->id)->select('s.*')->orderByDesc('s.id')->limit(40)->get();
$responses=DB::table('discussion_replies as r')->join('discussions as d','d.id','=','r.discussion_id')->where('d.account_id',$account->id)->where('r.account_id','<>',$account->id)->select('r.*')->orderByDesc('r.id')->limit(15)->get();
@endphp
<h2>Trạng thái đơn hàng</h2>
@forelse($updates as $u)
<a class="panel hlUpdate" href="/account"><span>Đơn #{{ $u->order_id }} · {{ $u->shop_name }}</span><strong>{{ $states[$u->status]??$u->status }}</strong></a>
@empty
<p class="panel">Chưa có cập nhật đơn hàng.</p>
@endforelse
<h2>Phản hồi thảo luận</h2>
@forelse($responses as $r)
<a class="panel hlUpdate" href="/discussion?thread={{ $r->discussion_id }}#post-{{ $r->discussion_id }}"><strong>Thành viên #{{ $r->account_id }} đã bình luận</strong><span>{{ Illuminate\Support\Str::limit($r->body,120) }}</span></a>
@empty
<p class="panel">Chưa có bình luận mới.</p>
@endforelse
<script>document.addEventListener('visibilitychange',()=>{if(!document.hidden&&document.querySelector('#hlPanel')?.hidden)location.reload()})</script>
@endif
W03END
cat > /tmp/split.php <<'W03END'
<?php
function cut5($s,$a,$b){$i=strpos($s,$a);$j=strpos($s,$b,$i);if($i===false||$j===false)throw new Exception($a);return substr($s,$i,$j-$i);}
$dir='resources/views/';$f=$dir.'market.blade.php';$s=file_get_contents($f);
$cards=cut5($s,'<div class="{{ request(\'product_id\')','</section>');
file_put_contents($dir.'hlcards.blade.php',$cards);
$home=cut5($s,'<section class="hero"','<section id="gio"');
$cart=cut5($s,'<section id="gio"',"@include('feed')");
$cart=str_replace('/#gio','/cart',$cart);
$pages=<<<'BLADE'
@if(request()->is('cart'))
@if ($errors->any())<div class="notice" role="alert">{{ $errors->first() }}</div>@endif
%%cart%%
@php
$items=collect($cart)->flatMap(fn($shop)=>$shop['items'])->pluck('variant');
$skip=$items->pluck('product_id')->merge(DB::table('variants')->whereIn('id',array_keys(session('cart',[])))->pluck('product_id'))->all();
$products=$products->except($skip)->filter(fn($v)=>$v->sum('stock')>0)->sortByDesc(fn($v)=>$items->pluck('course')->contains($v->first()->course)?1:0)->take(4);
@endphp
@if($products->isNotEmpty())
<section id="hlRec"><h2>Gợi ý cho bạn</h2>
@include('hlcards')
</section>
@endif
@elseif(request()->is('notifications'))
@include('hlinbox')
@elseif(request()->is('discussion')||request()->is('assistant'))
<div class="hlPage">
@if ($errors->any())<p class="notice" role="alert">{{ $errors->first() }}</p>@endif
@if(request()->is('discussion'))
@include('feed')
@else
@include('tutor')
@endif
</div>
@else
%%home%%
@endif
BLADE;
$s=substr($s,0,strpos($s,'<section class="hero"')).str_replace(['%%cart%%','%%home%%'],[$cart,$home],$pages)."\n</main>\n<footer class=\"wrap\">Học Liệu · W03</footer>\n</body></html>";
$s=str_replace('<small>',"@unless(request()->is('discussion','assistant'))\n<small>",$s);
$s=str_replace('</small>',"</small>\n@endunless",$s);
$s=str_replace('Học Phần | Sàn học liệu',"{{ ['cart'=>'Giỏ hàng','notifications'=>'Thông báo','discussion'=>'Thảo luận','assistant'=>'Trợ lý'][request()->path()]??'Sàn học liệu' }} · Học Liệu",$s);
file_put_contents($f,$s);
foreach(['account','study','market'] as $name){
 $file=$dir.$name.'.blade.php';$s=file_get_contents($file);
 $s=preg_replace('~<header>.*?</header>~s',"@include('hlnav')\n",$s);
 $s=str_replace(['Học Phần','style.css?v=frame4','</body>','</head>'],['Học Liệu','style.css?v=dock5',"\n@include('hldock')\n</body>",'<script>if(self!==top)document.documentElement.classList.add("mini")</script></head>'],$s);
 if($name==='study')$s=str_replace("@include('tutor')",'<a href="/assistant" class="button">Mở trợ lý Toán rời rạc ↗</a>',$s);
 file_put_contents($file,$s);
}
$r=file_get_contents('routes/web.php');
$r=str_replace("Route::get('/', function (Request \$request, Checkout \$checkout) {", <<<'PHP5'
$hlPage = function (Request $request, Checkout $checkout) {
    if($request->is('/')&&$request->boolean('saved'))return redirect('/notifications?saved=1');
    if($request->is('/')&&$request->filled('buy'))return redirect('/cart?buy='.$request->integer('buy'));
PHP5,$r);
$r=preg_replace('~\n\}\);\s*Route::post\(\x27/cart\x27,~',"\n};\nforeach(['/','/cart','/discussion','/assistant','/notifications'] as \$path)Route::get(\$path,\$hlPage);\nRoute::post('/cart',",$r,1);
$r=str_replace(["if(\$request->boolean('saved'))","'/?buy=","'/#gio","'/#don","'/#thaoluan","'/#post-"],["if(false)","'/cart?buy=","'/cart#gio","'/cart#don","'/discussion#thaoluan","'/discussion#post-"],$r);
$r=preg_replace('~^    if\(false\).*favorites.*$~m','',$r);
$r=str_replace("DB::table('discussions')->latest()->limit(20)","DB::table('discussions')->when(\$request->integer('thread'),fn(\$query,\$id)=>\$query->where('id',\$id))->latest()->limit(20)",$r);
if(!str_contains($r,'$hlPage = function')||!str_contains($r,'Route::get($path,$hlPage)'))throw new Exception('route');
file_put_contents('routes/web.php',$r);
$file='routes/study.php';file_put_contents($file,str_replace(['/study#troly','/#post-'],['/assistant#troly','/discussion#post-'],file_get_contents($file)));
$file=$dir.'feed.blade.php';file_put_contents($file,str_replace('href="/account"','target="_top" href="/account"',file_get_contents($file)));
W03END
php /tmp/split.php
php -l routes/web.php
php -l routes/study.php
rm /tmp/split.php
W03DOCK

RUN <<'SHOP6'
set -e
cat >> public/style.css <<'W03END'

.mall{background:linear-gradient(112deg,#062739,#075467 70%,#08616d);color:#f4fdff;border-bottom:0;position:relative;box-shadow:0 4px 20px #03152414}.mall .wrap{padding:0 28px 17px}.mall a,.mall .brand,.mall label{color:#f3fcff}.mall svg{flex-shrink:0}.mall a{display:inline-flex;align-items:center;gap:6px;text-decoration:none}.mall a:hover{color:#affaff}.utility,.mallRow,.mallSearch,.mallFilter,.info6{display:flex;align-items:center}.utility{gap:20px;font-size:14px;min-height:46px;flex-wrap:wrap}.utility a:nth-child(3){margin-left:auto}.utility .theme-picker{display:flex;align-items:center;gap:7px}.utility select{padding:4px 7px;font-size:13px;border-radius:8px;min-height:0;height:30px}.mallRow{gap:32px;margin-top:6px}.mall .brand{font-size:27px;white-space:nowrap;letter-spacing:-1px}.mall .brand span{color:#7ffff4;margin-left:-5px}.mall .brand svg{color:#8af6ee;margin-right:5px}.mallSearch{flex:1;min-width:0;border-radius:13px;background:white;padding:4px;box-shadow:0 3px 14px #00182520}.mallSearch:focus-within{outline:3px solid #6ee8eb}.mall .mallSearch input[type=search]{flex:1;background:white!important;border:0;color:#112b38!important;outline:0;min-width:0;width:100%;padding:9px 14px;box-shadow:none;font-size:16px}.mallSearch input::placeholder{color:#607785}.mallSearch button{border-radius:10px;background:#007789;color:white;width:64px;height:40px;display:grid;place-content:center}.basket{font-weight:650}.basket b{background:#ffcf97;color:#492809;border-radius:30px;font-size:13px;min-width:22px;padding:2px 6px;text-align:center}
.wrap .shortcuts{display:grid;grid-template-columns:repeat(6,minmax(0,1fr));gap:10px;background:var(--surface);border-radius:20px;border:1px solid var(--line);padding:16px 8px;margin:18px 0 28px}.shortcuts a{display:grid;justify-items:center;gap:8px;color:var(--ink);font-size:15px;font-weight:650;text-decoration:none;text-align:center}.shortcuts span{width:50px;height:50px;border-radius:17px;display:grid;place-items:center;transition:transform .2s ease}.shortcuts a:hover span{transform:translateY(-4px) rotate(-5deg)}.course-links a{border-radius:30px;padding:8px 18px}.course-links a[aria-current=true]{background:var(--accent);color:var(--button-ink)}.section-head h2,#hlRec h2{padding-left:13px;border-left:5px solid var(--accent);line-height:1.15;margin:8px 0}.section-head>span{color:var(--muted);font-size:14px}.mallFilter{background:var(--surface);border:1px solid var(--line);padding:12px;gap:10px;flex-wrap:wrap;border-radius:16px;margin:14px 0 20px}.mallFilter select,.mallFilter button{padding:9px 14px}.mallFilter a{font-size:14px;text-decoration:underline;text-underline-offset:4px;margin:0 6px}.mallFilter strong{margin-right:auto;overflow-wrap:anywhere}.visual6{display:block;position:relative}.visual6 .cover{overflow:hidden;border-radius:0}.kind6{position:absolute;top:12px;left:0;color:white;background:#075c6fef;padding:5px 11px;border-radius:0 9px 9px 0;font-size:12px;font-weight:700;box-shadow:0 2px 8px #001a301c}.grid .card{border-radius:19px;overflow:hidden;transition:transform .2s,box-shadow .2s;box-shadow:0 5px 18px #02162709}.grid .card:hover{transform:translateY(-3px);border-color:var(--accent);box-shadow:0 10px 26px #031d311c}.grid .cover .textbook{transition:transform .25s}.grid .visual6:hover .textbook{transform:scale(1.045)}.grid .body .muted{font-size:13px;display:inline-flex;align-items:center;gap:6px;text-decoration:none}.grid .body h3{font-size:18px;line-height:1.32;margin:9px 0 4px}.grid .body .price{color:var(--accent);font-size:21px;font-weight:800;margin:8px 0}.grid .body>a:not(.muted){font-size:14px;text-decoration:none;color:var(--accent)}.info6{justify-content:space-between;color:var(--muted);font-size:13px;margin:4px 0 13px}.info6 span:last-child{border:1px solid var(--line);border-radius:12px;padding:2px 8px}.grid .body .add button{display:flex;align-items:center;justify-content:center;gap:8px}.hlUpdate{border-left:4px solid var(--accent);text-decoration:none}.hlUpdate strong{background:color-mix(in srgb,var(--accent) 10%,transparent);padding:6px 12px;border-radius:18px}#gio>p:has(strong){background:color-mix(in srgb,var(--accent) 9%,transparent);padding:15px 18px;border-radius:13px;text-align:right;color:var(--accent)}#gio .shop h3{display:flex;align-items:center;gap:8px}#gio .shop h3 svg{color:var(--accent)}.mini footer{display:none}
@media(max-width:880px){.mallRow{flex-wrap:wrap;gap:12px;justify-content:space-between}.mallSearch{order:3;flex:1 0 100%}.utility{gap:10px 16px;padding:8px 0}.utility a:nth-child(3){margin-left:0}.mall .wrap{padding:0 16px 14px}.utility .theme-picker{margin-left:auto}.mall .brand{font-size:23px}.mall .basket{font-size:14px}.wrap .shortcuts{grid-template-columns:repeat(3,minmax(0,1fr));row-gap:17px}.shortcuts a{font-size:14px}.mallSearch button{width:46px}.mall .mallSearch input[type=search]{font-size:14px;padding:9px}.mallFilter select{flex:1 1 145px}.mallFilter strong{flex-basis:100%}}
@media(max-width:520px){.utility{font-size:13px;gap:10px;justify-content:space-between}.utility .theme-picker{margin-left:0}.mall .brand svg{width:25px}.mall .basket{gap:4px}.shortcuts a{font-size:13px}.mallFilter select{flex-basis:100%}.mallFilter button{flex:1}.mall .wrap{padding-inline:12px}.mallRow{gap:8px}.mall .brand{font-size:21px}.wrap .shortcuts{padding-inline:4px;gap:13px 2px}}
@media(prefers-reduced-motion:reduce){.grid .card:hover,.shortcuts a:hover span,.grid .visual6:hover .textbook{transform:none}}

W03END
cat > resources/views/hlnav.blade.php <<'W03END'
<header class="mall"><div class="wrap">
<div class="utility"><a href="/#hoclieu">Cửa hàng</a><a href="/study">Góc học tập</a><a href="/notifications"><svg aria-hidden="true" width="17" height="17" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M5 10a7 7 0 0 1 14 0v4l2 3H3l2-3zM10 20q2 3 4 0"/></svg>Thông báo</a><a href="/account"><svg aria-hidden="true" width="17" height="17" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M16 7a4 4 0 1 1-8 0 4 4 0 1 1 8 0M4 21a8 7 0 0 1 16 0"/></svg>{{ $account ? 'Tài khoản' : 'Đăng nhập' }}</a>@include('partials.theme')</div>
<div class="mallRow"><a class="brand" href="/"><svg aria-hidden="true" width="33" height="33" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M12 6Q7 2 2 5v14q5-3 10 1 5-4 10-1V5q-5-3-10 1v14"/></svg>Học Liệu<span>.</span></a>
<form class="mallSearch" action="/#hoclieu" method="get" role="search"><input type="search" name="q" value="{{ request('q') }}" maxlength="80" aria-label="Tìm học liệu" placeholder="Tìm giáo trình, sách tham khảo, học cụ…"><button aria-label="Tìm kiếm"><svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M17 10a7 7 0 1 1-14 0 7 7 0 1 1 14 0M15 15l6 6"/></svg></button></form>
<a class="basket" href="/cart"><svg aria-hidden="true" width="25" height="25" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M2 3h3l3 13h11l3-10H6M10 20a1 1 0 1 1-2 0 1 1 0 0 1 2 0M20 20a1 1 0 1 1-2 0 1 1 0 0 1 2 0"/></svg>Giỏ hàng <b>{{ array_sum(session('cart',[])) }}</b></a></div></div></header>
W03END
cat > resources/views/quick6.blade.php <<'W03END'
<nav class="shortcuts" aria-label="Khám phá nhanh"><a href="/?kind=Giáo%20trình#hoclieu"><span style="color:#007e95;background:#dbf6fa"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M12 6Q7 2 2 5v14q5-3 10 1 5-4 10-1V5q-5-3-10 1v14"/></svg></span>Giáo trình</a><a href="/?kind=Tham%20khảo#hoclieu"><span style="color:#7751c3;background:#eee7ff"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M2 7l10-5 10 5-10 5zM2 12l10 5 10-5M2 17l10 5 10-5"/></svg></span>Tham khảo</a><a href="/?kind=Học%20cụ#hoclieu"><span style="color:#bc5123;background:#ffebdb"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M4 16L16 4q2-2 4 0t0 4L8 20l-5 1zM14 6l4 4M5 15l4 4"/></svg></span>Học cụ</a><a href="/study#lop"><span style="color:#127c59;background:#dff8eb"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M2 8l10-5 10 5-10 5zM6 10v6q6 6 12 0v-6M22 8v9"/></svg></span>Lớp online</a><a href="/discussion"><span style="color:#355fc1;background:#e3edff"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M21 11a9 9 0 0 1-9 9 10 10 0 0 1-4-.9L3 21l1.5-5A9 9 0 1 1 21 11ZM7 10h10M7 14h6"/></svg></span>Thảo luận</a><a href="/notifications?saved=1"><span style="color:#c73c6d;background:#ffe4ef"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M12 21L3 12C-2 4 7 0 12 6c5-6 14-2 9 6z"/></svg></span>Yêu thích</a></nav>
W03END
cat > /tmp/visual6 <<'W03END'
<a class="visual6" href="/?product_id={{ $product->product_id }}#hoclieu" aria-label="Xem {{ $product->name }}">
@include('partials.cover')
<span class="kind6">{{ $product->kind }}</span></a>
W03END
cat > /tmp/rating6 <<'W03END'
<div class="info6"><span>{{ $variants->count() }} phiên bản</span><span>{{ $variants->sum('stock')?'Còn hàng':'Hết hàng' }}</span></div>
W03END
cat > /tmp/filter6 <<'W03END'
<form class="mallFilter" method="get" action="/#hoclieu">
@foreach(['course','shop_id','q'] as $field)
@if(request()->filled($field))<input type="hidden" name="{{ $field }}" value="{{ request($field) }}">@endif
@endforeach
@if(request()->filled('q'))<strong>Kết quả cho “{{ request('q') }}”</strong>@endif
<select name="kind" aria-label="Loại học liệu"><option value="">Tất cả loại</option>
@foreach (['Giáo trình','Tham khảo','Học cụ'] as $kind)
<option @selected(request('kind') === $kind)>{{ $kind }}</option>
@endforeach
</select><select aria-label="Sắp xếp" name="sort"><option value="">Gợi ý</option><option value="low" @selected(request('sort')==='low')>Giá thấp đến cao</option><option value="high" @selected(request('sort')==='high')>Giá cao đến thấp</option><option value="new" @selected(request('sort')==='new')>Mới nhất</option></select><button>Lọc</button><a href="/#hoclieu">Xóa lọc</a></form>
@php
$products=match(request('sort')){'low'=>$products->sortBy(fn($v)=>$v->min('price')),'high'=>$products->sortByDesc(fn($v)=>$v->min('price')),'new'=>$products->sortKeysDesc(),default=>$products};
@endphp

W03END
cat > /tmp/shop6.php <<'W03END'
<?php
$d='resources/views/';
foreach(['market','hlcards'] as $name){
$f=$d.$name.'.blade.php';$s=file_get_contents($f);
if($name==='market'){
$a=strpos($s,'<form class="filters" method="get"');$b=strpos($s,'</form>',$a);if($a===false||$b===false)throw new Exception('filters');
$s=substr($s,0,$a).file_get_contents('/tmp/filter6').substr($s,$b+7);
$s=str_replace('<div class="course-links">',"\n@include('quick6')\n<div class=\"course-links\">",$s);
$s=str_replace('<div class="shop"><h3>','<div class="shop"><h3><svg aria-hidden="true" width="21" height="21" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M4 11v10h16V11M5 3h14l3 6q-2 5-5 1-2 4-5 0-3 4-5 0-3 4-5-1zM10 21v-6h4v6"/></svg>',$s);
$s=str_replace('<a href="/#hoclieu">Tất cả</a>','<a aria-current="{{ !request()->filled(\'course\')?\'true\':\'false\' }}" href="/#hoclieu">Tất cả</a>',$s);
$s=str_replace('<a href="/?course=', '<a aria-current="{{ request(\'course\')===$course?\'true\':\'false\' }}" href="/?course=', $s);
}
$s=str_replace("@include('partials.cover')",file_get_contents('/tmp/visual6'),$s);
$s=str_replace('<form method="post" action="/cart" class="add">',file_get_contents('/tmp/rating6').'<form method="post" action="/cart" class="add">',$s);
$s=str_replace('>Thêm vào giỏ</button>','><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M2 3h3l3 13h11l3-10H6M10 20a1 1 0 1 1-2 0 1 1 0 0 1 2 0M20 20a1 1 0 1 1-2 0 1 1 0 0 1 2 0"/></svg>Thêm vào giỏ</button>',$s);
$s=str_replace('>{{ $product->shop }}</a>','><svg aria-hidden="true" width="15" height="15" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M4 11v10h16V11M5 3h14l3 6q-2 5-5 1-2 4-5 0-3 4-5 0-3 4-5-1zM10 21v-6h4v6"/></svg>{{ $product->shop }}</a>',$s);
file_put_contents($f,$s);
}
W03END
php /tmp/shop6.php
sed -i 's/style.css?v=dock5/style.css?v=shop6/g' resources/views/*.blade.php
rm /tmp/shop6.php /tmp/visual6 /tmp/rating6 /tmp/filter6
SHOP6

RUN echo 'html:root[data-phase] body header.mall{background:linear-gradient(112deg,#062739,#075467 70%,#08616d)!important;color:#f3fcff}html:root[data-phase]:not([data-phase=night]) body header.mall{background:linear-gradient(115deg,#064959,#006477 70%,#006070)!important}.mall .brand span{color:#98fff7!important}.mall .utility select{background:#fff!important;color:#123344!important}.wrap #hoclieu .grid,.wrap #hlRec .grid,.wrap:has(.hlTabs) .grid{grid-template-columns:repeat(auto-fill,minmax(min(100%,270px),1fr))}' >> public/style.css && sed -i 's/style.css?v=shop6/style.css?v=shop7/g' resources/views/*.blade.php

RUN <<'EXCHANGE8'
set -e
cat > resources/views/quick6.blade.php <<'W03END'
<nav class="shortcuts" aria-label="Khám phá nhanh"><a href="/?kind=Giáo%20trình#hoclieu"><span style="color:#007e95;background:#dbf6fa"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M12 6Q7 2 2 5v14q5-3 10 1 5-4 10-1V5q-5-3-10 1v14"/></svg></span>Giáo trình</a><a href="/?kind=Tham%20khảo#hoclieu"><span style="color:#7751c3;background:#eee7ff"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M2 7l10-5 10 5-10 5zM2 12l10 5 10-5M2 17l10 5 10-5"/></svg></span>Tham khảo</a><a href="/?kind=Học%20cụ#hoclieu"><span style="color:#bc5123;background:#ffebdb"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M4 16L16 4q2-2 4 0t0 4L8 20l-5 1zM14 6l4 4M5 15l4 4"/></svg></span>Học cụ</a><a href="/study#lop"><span style="color:#127c59;background:#dff8eb"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M2 8l10-5 10 5-10 5zM6 10v6q6 6 12 0v-6M22 8v9"/></svg></span>Lớp online</a><a href="/discussion"><span style="color:#355fc1;background:#e3edff"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M21 11a9 9 0 0 1-9 9 10 10 0 0 1-4-.9L3 21l1.5-5A9 9 0 1 1 21 11ZM7 10h10M7 14h6"/></svg></span>Thảo luận</a><a href="/exchange"><span style="color:#b33464;background:#ffe4ef"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M3 7h17l-5-5M21 17H4l5 5"/></svg></span>Trao đổi tài liệu và đồ dùng</a></nav>
W03END
cat > resources/views/exchange.blade.php <<'W03END'
<!doctype html><html lang="vi"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Trao đổi tài liệu và đồ dùng · Học Liệu</title><script src="/theme.js"></script><link rel="stylesheet" href="/style.css?v=exchange8"></head><body>
@include('hlnav')
<main class="wrap exchange8">
<section class="panel intro8"><div><small>HỌC LIỆU · CỘNG ĐỒNG SINH VIÊN</small><h1>Trao đổi tài liệu và đồ dùng</h1><p>Chia sẻ giáo trình, tìm học cụ và thỏa thuận trực tiếp với bạn học.</p></div>
@if(!$account)<a class="button" href="/account">Đăng nhập để đăng tin</a>@endif
</section>
@if(session('notice'))<p class="notice" role="status">{{ session('notice') }}</p>@endif
@if($errors->any())<p class="notice" role="alert">{{ $errors->first() }}</p>@endif
@if($account)
<details class="panel" @if($errors->has('title')||$errors->has('body')) open @endif><summary>＋ Đăng tin trao đổi</summary>
<form action="/exchange" method="post" class="add">@csrf
<label>Loại vật phẩm<select name="kind"><option>Tài liệu</option><option @selected(old('kind')==='Đồ dùng')>Đồ dùng</option></select></label>
<label>Tiêu đề<input name="title" required maxlength="100" value="{{ old('title') }}" placeholder="Ví dụ: Đổi giáo trình Toán rời rạc lấy máy tính cầm tay"></label>
<label>Nội dung công khai<textarea name="body" minlength="5" maxlength="1000" rows="3" required placeholder="Mô tả tình trạng, món muốn đổi và khu vực gặp. Không ghi số điện thoại hay địa chỉ nhà.">{{ old('body') }}</textarea></label><button>Đăng tin</button></form></details>
@endif
<nav class="hlTabs"><a href="/exchange" class="{{ !request()->hasAny(['mine','inbox'])?'active':'' }}">Tất cả tin</a>
@if($account)<a href="/exchange?mine=1" class="{{ request()->boolean('mine')?'active':'' }}">Tin của tôi</a><a href="/exchange?inbox=1" class="{{ request()->boolean('inbox')?'active':'' }}">Tin nhắn ({{ $notes->count() }})</a>@endif</nav>
@if($account && request()->boolean('inbox'))
@forelse($notes as $conversation)
@php($last=$conversation->first())
@php($peer=$last->sender==$account->id?$last->recipient:$last->sender)
<section class="panel"><h3>{{ $last->title }} · Thành viên #{{ $peer }}</h3>
@foreach($conversation->reverse() as $n)
<p class="bubble"><strong>{{ $n->sender==$account->id?'Bạn':'Thành viên #'.$peer }}</strong> · {{ $n->body }}</p>
@endforeach
@if(!$last->closed)
<form class="write" method="post" action="/exchange/{{ $last->post_id }}/send">@csrf<input type="hidden" name="peer" value="{{ $peer }}"><input name="message" maxlength="600" required placeholder="Viết tin nhắn" aria-label="Trả lời"><button>Gửi</button></form>
@else<p>Đã kết thúc</p>@endif</section>
@empty<p class="panel">Bạn chưa có tin nhắn trao đổi.</p>@endforelse
@else
<form action="/exchange" class="mallFilter">
@if(request()->boolean('mine'))<input type="hidden" name="mine" value="1">@endif
<input name="q" aria-label="Tìm tin" placeholder="Tìm theo tên tài liệu, đồ dùng…" maxlength="100" value="{{ request('q') }}"><select name="kind" aria-label="Phân loại"><option value="">Tất cả loại</option><option @selected(request('kind')==='Tài liệu')>Tài liệu</option><option @selected(request('kind')==='Đồ dùng')>Đồ dùng</option></select><button>Tìm tin</button></form>
<div class="ads8">
@forelse($ads as $ad)
<article class="panel"><small>{{ $ad->kind }} · Thành viên #{{ $ad->account_id }} · {{ \Carbon\Carbon::parse($ad->created_at,'UTC')->timezone('Asia/Ho_Chi_Minh')->format('d/m/Y') }}</small><h3>{{ $ad->title }}</h3><p style="white-space:pre-line">{{ $ad->body }}</p>
@if($ad->closed)<strong>Đã kết thúc</strong>
@elseif(!$account)<a href="/account">Đăng nhập để nhắn tin</a>
@elseif($ad->account_id==$account->id)<form method="post" action="/exchange/{{ $ad->id }}/close">@csrf<button class="light">Kết thúc trao đổi</button></form>
@else<details><summary>Nhắn riêng</summary><form class="add" method="post" action="/exchange/{{ $ad->id }}/send">@csrf<textarea aria-label="Tin nhắn riêng" name="message" maxlength="600" required placeholder="Bạn muốn trao đổi thế nào?"></textarea><button>Gửi tin</button></form></details>@endif</article>
@empty
<section class="panel empty8"><svg aria-hidden="true" width="40" height="40" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M12 6Q7 2 2 5v14q5-3 10 1 5-4 10-1V5q-5-3-10 1v14"/></svg><h2>{{ request()->filled('q')||request()->filled('kind')?'Chưa tìm thấy tin phù hợp':'Chưa có tin trao đổi' }}</h2><p>{{ $account?'Mở mục Đăng tin trao đổi để chia sẻ món bạn có.':'Đăng nhập để chia sẻ tài liệu hoặc đồ dùng của bạn.' }}</p></section>
@endforelse</div>
<nav class="hlTabs">@if($ads->previousPageUrl())<a href="{{ $ads->previousPageUrl() }}">Trang trước</a>@endif @if($ads->nextPageUrl())<a href="{{ $ads->nextPageUrl() }}">Trang sau</a>@endif</nav>
@endif
</main>
@include('hldock')
</body></html>
W03END
cat >> public/style.css <<'W03END'

.wrap .shortcuts a{align-content:start;line-height:1.35;text-wrap:balance;min-width:0}.exchange8 .intro8{background:linear-gradient(114deg,#08445a,#076d73);color:#fff;padding:clamp(20px,4vw,44px);border-radius:24px}.exchange8 .intro8 small{color:#b6fff5;font-weight:700;letter-spacing:.1em}.intro8 h1{font-size:clamp(26px,4vw,43px);line-height:1.18;margin:12px 0;color:#fff}.intro8 .button{display:inline-block;background:#c3fff4;color:#073a48;padding:11px 18px;border-radius:14px;text-decoration:none}.exchange8 summary{font-weight:700;color:var(--accent);cursor:pointer}.exchange8 details form{margin-top:16px}.exchange8 .mallFilter input{flex:1 1 260px;min-width:0}.ads8{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,330px),1fr));gap:14px}.ads8 .panel{margin:0}.empty8{text-align:center;grid-column:1/-1}.empty8 svg{color:var(--accent);margin:16px}.exchange8 .hlTabs{flex-wrap:wrap}.exchange8 .add label{grid-template-columns:minmax(0,1fr)}

W03END
cat > database/migrations/2026_12_13_000002_exchange.php <<'W03END'
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\Schema;
return new class extends Migration {
 public function up(): void {
 Schema::create('exchange_posts',function($t){$t->id();$t->foreignId('account_id')->constrained('accounts')->cascadeOnDelete();$t->string('title',100);$t->string('kind',40);$t->text('body');$t->boolean('closed')->default(false);$t->timestamps();});
 Schema::create('exchange_notes',function($t){$t->id();$t->foreignId('post_id')->constrained('exchange_posts')->cascadeOnDelete();$t->foreignId('sender')->constrained('accounts')->cascadeOnDelete();$t->foreignId('recipient')->constrained('accounts')->cascadeOnDelete();$t->text('body');$t->timestamps();});
 }
 public function down(): void {Schema::dropIfExists('exchange_notes');Schema::dropIfExists('exchange_posts');}
};
W03END
cat >> routes/web.php <<'W03END'

Route::get('/exchange',function(Request $request){
 $account=account($request);
 $filter=$request->validate(['kind'=>'nullable|in:Tài liệu,Đồ dùng','q'=>'nullable|string|max:100']) ;
 $list=DB::table('exchange_posts');
 if($request->boolean('mine')){if(!$account)return redirect('/account');$list->where('account_id',$account->id);}else $list->where('closed',false);
 if(!empty($filter['kind']))$list->where('kind',$filter['kind']);
 if(!empty($filter['q']))$list->where('title','like','%'.$filter['q'].'%');
 $ads=$list->orderByDesc('id')->simplePaginate(12)->withQueryString();
 $notes=$account?DB::table('exchange_notes as n')->join('exchange_posts as p','n.post_id','=','p.id')->where(function($q)use($account){$q->where('n.sender',$account->id)->orWhere('n.recipient',$account->id);})->select('n.*','p.title','p.closed','p.account_id')->orderByDesc('n.id')->limit(100)->get()->groupBy(fn($n)=>$n->post_id.'-'.($n->sender==$account->id?$n->recipient:$n->sender)):collect();
 return view('exchange',compact('account','ads','notes'));
});
Route::post('/exchange',function(Request $request){
 $u=account($request);abort_unless($u,403);
 $data=$request->validate(['title'=>'required|string|max:100','kind'=>'required|in:Tài liệu,Đồ dùng','body'=>'required|string|min:5|max:1000']);
 DB::table('exchange_posts')->insert($data+['account_id'=>$u->id,'created_at'=>now(),'updated_at'=>now()]);return redirect('/exchange')->with('notice','Đã đăng tin trao đổi.');
})->middleware('throttle:6,1');
Route::post('/exchange/{id}/close',function(Request $request,int $id){
 $u=account($request);abort_unless($u,403);DB::table('exchange_posts')->where('id',$id)->where('account_id',$u->id)->update(['closed'=>true,'updated_at'=>now()]);return redirect('/exchange?mine=1');
});
Route::post('/exchange/{id}/send',function(Request $request,int $id){
 $u=account($request);abort_unless($u,403);$data=$request->validate(['message'=>'required|string|max:600','peer'=>'nullable|integer']);
 DB::transaction(function()use($u,$id,$data){
 $post=DB::table('exchange_posts')->where('id',$id)->lockForUpdate()->first();abort_unless($post,404);
 if($post->closed)throw \Illuminate\Validation\ValidationException::withMessages(['message'=>'Tin này đã kết thúc.']);
 $to=$post->account_id;
 if($to==$u->id){$to=$data['peer']??0;abort_unless(DB::table('exchange_notes')->where('post_id',$id)->where('sender',$to)->where('recipient',$u->id)->exists(),403);}
 DB::table('exchange_notes')->insert(['post_id'=>$id,'sender'=>$u->id,'recipient'=>$to,'body'=>$data['message'],'created_at'=>now(),'updated_at'=>now()]);
 });return redirect('/exchange?inbox=1')->with('notice','Đã gửi tin nhắn.');
})->middleware('throttle:15,1');
W03END
sed -i 's/style.css?v=shop7/style.css?v=exchange8/g' resources/views/*.blade.php
php -l routes/web.php
php -l database/migrations/2026_12_13_000002_exchange.php
EXCHANGE8

RUN <<'SIDE9'
set -e
cat > resources/views/rail9.blade.php <<'W03END'
@if(!request()->is('/'))
<div class="layout9"><aside class="rail9"><details id="menu9" open><summary><svg aria-hidden="true" width="21" height="21" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M2 7l10-5 10 5-10 5zM2 12l10 5 10-5M2 17l10 5 10-5"/></svg> Danh mục <span aria-hidden="true">⌄</span></summary>
<nav aria-label="Danh mục học liệu">
<a href="/#hoclieu"><span style="color:#096076;background:#ddf6f9"><svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M4 11v10h16V11M5 3h14l3 6q-2 5-5 1-2 4-5 0-3 4-5 0-3 4-5-1zM10 21v-6h4v6"/></svg></span>Cửa hàng</a>
<a href="/?kind=Giáo%20trình#hoclieu"><span style="color:#007e95;background:#dbf6fa"><svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M12 6Q7 2 2 5v14q5-3 10 1 5-4 10-1V5q-5-3-10 1v14"/></svg></span>Giáo trình</a><a href="/?kind=Tham%20khảo#hoclieu"><span style="color:#7751c3;background:#eee7ff"><svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M2 7l10-5 10 5-10 5zM2 12l10 5 10-5M2 17l10 5 10-5"/></svg></span>Tham khảo</a><a href="/?kind=Học%20cụ#hoclieu"><span style="color:#bc5123;background:#ffebdb"><svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M4 16L16 4q2-2 4 0t0 4L8 20l-5 1zM14 6l4 4M5 15l4 4"/></svg></span>Học cụ</a><a href="/study#lop"><span style="color:#127c59;background:#dff8eb"><svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M2 8l10-5 10 5-10 5zM6 10v6q6 6 12 0v-6M22 8v9"/></svg></span>Lớp online</a><a href="/discussion"><span style="color:#355fc1;background:#e3edff"><svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M21 11a9 9 0 0 1-9 9 10 10 0 0 1-4-.9L3 21l1.5-5A9 9 0 1 1 21 11ZM7 10h10M7 14h6"/></svg></span>Thảo luận</a><a href="/exchange"><span style="color:#b33464;background:#ffe4ef"><svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M3 7h17l-5-5M21 17H4l5 5"/></svg></span>Trao đổi tài liệu và đồ dùng</a>
</nav><div class="sep9">Lối tắt của bạn</div><nav aria-label="Lối tắt của bạn">
<a href="/study"><span><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M2 8l10-5 10 5-10 5zM6 10v6q6 6 12 0v-6M22 8v9"/></svg></span>Góc học tập</a><a href="/assistant"><span><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M21 11a9 9 0 0 1-9 9 10 10 0 0 1-4-.9L3 21l1.5-5A9 9 0 1 1 21 11ZM7 10h10M7 14h6"/></svg></span>Trợ lý</a><a href="/cart"><span><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M2 3h3l3 13h11l3-10H6M10 20a1 1 0 1 1-2 0 1 1 0 0 1 2 0M20 20a1 1 0 1 1-2 0 1 1 0 0 1 2 0"/></svg></span>Giỏ hàng</a><a href="/notifications"><span><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M5 10a7 7 0 0 1 14 0v4l2 3H3l2-3zM10 20q2 3 4 0"/></svg></span>Thông báo</a><a href="/notifications?saved=1"><span><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M12 21L3 12C-2 4 7 0 12 6c5-6 14-2 9 6z"/></svg></span>Yêu thích</a><a href="/account"><span><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M16 7a4 4 0 1 1-8 0 4 4 0 1 1 8 0M4 21a8 7 0 0 1 16 0"/></svg></span>Tài khoản</a>
</nav></details></aside>
<script>(()=>{const m=document.getElementById('menu9'),small=matchMedia('(max-width: 1050px)');function size(){m.open=!small.matches}size();small.addEventListener('change',size);const links=[...m.querySelectorAll('a')];const here=links.find(a=>a.pathname===location.pathname&&a.search===location.search&&a.hash===location.hash)||links.find(a=>a.pathname===location.pathname&&!a.search&&!a.hash);if(here){here.setAttribute('aria-current','page');if(m.open&&here.offsetTop>m.clientHeight-55)m.scrollTop=here.offsetTop-m.clientHeight+65}})()</script>
@endif
W03END
cat >> public/style.css <<'W03END'

.layout9{display:grid;grid-template-columns:244px minmax(0,1fr);max-width:1510px;margin:0 auto;align-items:start;padding:0 18px;gap:22px}.layout9 main.wrap{padding-inline:0;min-width:0;margin:0 auto;width:100%;box-sizing:border-box}.rail9{position:sticky;top:16px;margin-top:18px;min-width:0}.rail9 details{position:relative;max-height:calc(100dvh - 36px);overflow-y:auto;overscroll-behavior:contain;scrollbar-width:thin;scrollbar-color:var(--line) transparent;background:var(--surface);border:1px solid var(--line);border-radius:19px;padding:9px;box-shadow:0 5px 20px #051b3109}.rail9 summary{display:flex;align-items:center;gap:11px;cursor:pointer;padding:12px 11px;font-size:18px;font-weight:750;list-style:none;color:var(--ink)}.rail9 summary::-webkit-details-marker{display:none}.rail9 summary svg{color:var(--accent)}.rail9 summary span{margin-left:auto;line-height:1}.rail9 details[open] summary span{transform:rotate(180deg)}.rail9 nav{display:grid;grid-template-columns:minmax(0,1fr);gap:3px;margin:0;padding:0;overflow:visible}.rail9 nav a{display:flex;align-items:center;gap:12px;white-space:normal;text-decoration:none;line-height:1.35;font-size:15px;font-weight:600;padding:8px 9px;border-radius:12px;color:var(--ink);min-width:0;transition:background .16s}.rail9 nav a span{border-radius:12px;flex:0 0 36px;height:36px;display:grid;place-items:center;background:color-mix(in srgb,var(--accent) 9%,transparent);color:var(--accent)}.rail9 a:hover,.rail9 a:focus-visible{background:color-mix(in srgb,var(--accent) 9%,transparent)}.rail9 a[aria-current=page]{background:color-mix(in srgb,var(--accent) 14%,transparent);color:var(--accent);box-shadow:inset 3px 0 var(--accent)}.sep9{margin:10px 8px 4px;border-top:1px solid var(--line);padding:14px 2px 6px;color:var(--muted);font-weight:650;font-size:14px}html.mini .layout9{display:block;padding:0}html.mini .rail9{display:none}html.mini .layout9 main.wrap{padding:12px}
@media(max-width:1050px){.layout9{display:block;padding:0 clamp(12px,3vw,26px)}.rail9{position:relative;top:auto;margin-top:14px}.rail9 details{max-height:68dvh;padding:5px 8px;border-radius:14px}.rail9 summary{padding:9px 8px;font-size:16px}.rail9 nav{grid-template-columns:repeat(2,minmax(0,1fr))}.layout9 main.wrap{padding-top:14px}}
@media(max-width:560px){.rail9 nav{grid-template-columns:minmax(0,1fr)}.rail9 nav a{padding:6px 8px}}

W03END
for name in market account study exchange; do
  file="resources/views/$name.blade.php"
  sed -i "s|<main |@include('rail9')\n<main |;s|</main>|</main>\n@if(!request()->is('/'))</div>@endif\n|;s/style.css?v=exchange8/style.css?v=rail9/g" "$file"
  grep -q "@include('rail9')" "$file"
done
SIDE9

RUN <<'TUTOR10'
set -e
cat > resources/views/tutor.blade.php <<'W03END'
<section class="panel" id="troly"><h2>Trợ lý học tập</h2>
@if ($account?->role === 'buyer' && config('study.key'))
<p class="muted">AI OpenAI · Câu hỏi sẽ được gửi đến OpenAI.</p>
<form class="add" action="/study/ask" method="post">@csrf
<label for="question">Bạn đang vướng ở bước nào?</label><textarea id="question" name="question" maxlength="800" rows="3" required></textarea><button>Hỏi trợ lý AI</button></form>
@if (session('study_answer'))<p class="reply" role="status">{{ session('study_answer') }}</p>@endif
@else
<p class="muted" id="engine">Tra cứu trên thiết bị · Chọn chủ đề hoặc nhập câu hỏi. Không dùng AI tạo sinh trong chế độ tra cứu.</p>
<div class="samples"><button type="button">Khóa chính và khóa ngoại</button><button type="button">KNN</button><button type="button">Naive Bayes</button><button type="button">Đệ quy</button><button type="button">Ngăn xếp và hàng đợi</button><button type="button">TCP và UDP</button><button type="button">Tiến trình và luồng</button><button type="button">Tìm kiếm nhị phân</button><button type="button">Quy nạp</button></div>
<form class="add" id="localTutor"><label for="question">Bạn đang vướng ở bước nào?</label><textarea id="question" maxlength="800" rows="3" required placeholder="Ví dụ: Khóa chính và khóa ngoại khác nhau thế nào?"></textarea><button id="askLocal" disabled>Tra cứu lời giải</button></form>
<div class="reply" role="status" id="answer" hidden></div>
<script src="/tutor-w03.js?v=multi10" defer></script>
@endif
</section>
W03END
cat > public/tutor-w03.js <<'W03END'
(()=>{
const by=id=>document.getElementById(id),q=by('question'),out=by('answer'),btn=by('askLocal'),form=by('localTutor');
const notes=[["khoa chinh|khoa ngoai|primary key|foreign key","Khóa chính và khóa ngoại\nKhóa chính định danh duy nhất mỗi dòng và không nhận NULL. Khóa ngoại tham chiếu đến khóa của bảng liên quan. Ví dụ SinhVien.MaSV là khóa chính, DangKy.MaSV là khóa ngoại để mỗi lượt đăng ký gắn với sinh viên tồn tại."],["knn|k nn|lang gieng gan nhat","KNN\nKNN phân lớp bằng cách tìm k mẫu gần nhất. Chuẩn hóa đặc trưng nếu thang đo khác nhau, tính khoảng cách, chọn k khoảng cách nhỏ nhất rồi bỏ phiếu. Ví dụ k = 3, nhãn A, B, A cho dự đoán A."],["naive bayes","Naive Bayes\nVới từng lớp C, nhân P(C) với tích các xác suất P(xᵢ | C), rồi chọn lớp có điểm lớn nhất. Phương pháp giả định các thuộc tính độc lập có điều kiện khi biết lớp."],["de quy|recursion","Đệ quy\nHàm đệ quy gọi lại chính nó với bài toán nhỏ hơn. Phải có điểm dừng. Ví dụ 0! = 1 và n! = n × (n−1)! với n nguyên dương. Tính 3! = 3 × 2 × 1 × 1 = 6."],["ngan xep|hang doi|stack|queue","Ngăn xếp và hàng đợi\nNgăn xếp lấy phần tử vào sau ra trước. Hàng đợi lấy phần tử vào trước ra trước. Thêm A rồi B, ngăn xếp lấy B trước còn hàng đợi lấy A trước."],["tcp|udp","TCP và UDP\nTCP cung cấp luồng byte có thứ tự, có xác nhận và truyền lại khi mất dữ liệu. UDP gửi từng datagram, không tự bảo đảm thứ tự hoặc giao thành công. Ví dụ truyền tệp qua SSH dùng TCP, thoại thời gian thực thường dùng UDP."],["tien trinh|luong trong he dieu hanh|process|thread","Tiến trình và luồng\nTiến trình có không gian địa chỉ riêng. Các luồng cùng tiến trình chia sẻ bộ nhớ nhưng có ngăn xếp và trạng thái thực thi riêng. Khi cùng sửa dữ liệu, cần đồng bộ để tránh tranh chấp."],["tim kiem nhi phan|binary search","Tìm kiếm nhị phân\nTrên mảng đã sắp xếp, so sánh giá trị cần tìm với phần tử giữa rồi loại nửa không thể chứa nó. Lặp đến khi tìm thấy hoặc khoảng tìm rỗng. Thời gian O(log n)."],
['chia het|bac cau','Quan hệ chia hết có tính bắc cầu.\n1. Nếu a | b (b chia hết cho a), ta có b = ak với k nguyên.\n2. Nếu b | c thì c = bm với m nguyên.\n3. Thay b vào, c = a(km). Vì km nguyên nên a | c.\nVí dụ 2 | 6 và 6 | 18 nên 2 | 18.'],
['to hop|chinh hop|hoan vi','Hãy xét việc đổi thứ tự có tạo ra kết quả mới không. Với n phần tử phân biệt, chọn k phần tử không lặp.\n• Không xét thứ tự dùng C(n,k) = n! / (k!(n−k)!).\n• Có xét thứ tự dùng A(n,k) = n! / (n−k)!.\n• Xếp cả n phần tử có n! hoán vị.\nVí dụ chọn 2 trong 5 bạn có 10 cách, còn chọn lớp trưởng và lớp phó có 20 cách.'],
['euler','Với đồ thị vô hướng, bỏ các đỉnh cô lập rồi kiểm tra liên thông. Nếu có cạnh và phần còn lại liên thông, hãy đếm số đỉnh bậc lẻ.\n• 0 đỉnh lẻ có chu trình Euler.\n• 2 đỉnh lẻ có đường đi Euler mở từ đỉnh lẻ này đến đỉnh lẻ kia.\n• Nhiều hơn 2 thì không có đường đi qua mỗi cạnh đúng một lần.'],
['quy nap','Chứng minh 1 + … + n = n(n+1)/2 với n ≥ 1.\n1. Cơ sở n = 1 cho hai vế bằng 1.\n2. Giả sử công thức đúng với k ≥ 1.\n3. Thêm k+1 vào tổng, được k(k+1)/2 + (k+1) = (k+1)(k+2)/2. Đây là công thức tại k+1.'],
['phan xa|doi xung|tuong duong|quan he','Một quan hệ tương đương cần ba tính chất.\n• Phản xạ, mọi a đều có aRa.\n• Đối xứng, nếu aRb thì bRa.\n• Bắc cầu, nếu aRb và bRc thì aRc.\nVí dụ cùng số dư khi chia cho 3 là quan hệ tương đương.'],
['menh de|chan tri|keo theo|logic','Với n biến mệnh đề, bảng chân trị có 2ⁿ dòng. Liệt kê các tổ hợp đúng sai rồi tính từng biểu thức con. Mệnh đề P ⇒ Q tương đương ¬P ∨ Q, chỉ sai khi P đúng và Q sai.'],
['tap hop|giao hop|bao ham','Với hai tập hữu hạn, |A ∪ B| = |A| + |B| − |A ∩ B|. Phải trừ phần giao vì đã đếm hai lần. Ví dụ 12 bạn học C, 8 bạn học Java, 5 bạn học cả hai thì có 15 bạn học ít nhất một môn.'],
['do thi|bac dinh|cay khung','Trong đồ thị vô hướng, tổng bậc các đỉnh bằng hai lần số cạnh vì mỗi cạnh có hai đầu mút. Khuyên đóng góp 2 vào bậc. Ví dụ tam giác có tổng bậc 6 và 3 cạnh.'],
['dirichlet|chuong bo cau','Nếu phân n vật vào k hộp với k > 0 thì có ít nhất một hộp chứa từ ⌈n/k⌉ vật trở lên. Ví dụ 13 người và 12 tháng sinh thì có ít nhất 2 người cùng tháng sinh.']];
function lookup(s){const text=' '+s.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g,'').replace(/đ/g,'d').replace(/[^a-z0-9]+/g,' ')+' ';const hit=notes.find(([keys])=>keys.split('|').some(k=>text.includes(' '+k+' ')));return 'Tra cứu cục bộ · Kiến thức liên quan\n\n'+(hit?hit[1]:'Chưa có bài khớp. Hãy thử một chủ đề phía trên hoặc nhập từ khóa như khóa chính, KNN, đệ quy, TCP, tiến trình, tập hợp hay logic.');}
let model=null;btn.disabled=false;
async function setup(){try{if(!window.LanguageModel||await LanguageModel.availability()!=='available')return;model=await LanguageModel.create({initialPrompts:[{role:'system',content:'Bạn là trợ lý học tập đa môn cho sinh viên. Tự nhận diện môn học từ câu hỏi, hỏi lại khi dữ kiện thiếu. Giải thích bằng tiếng Việt theo từng bước, kèm ví dụ và cách kiểm tra. Không bịa nguồn. Nêu rõ khi chưa chắc chắn.'}]});by('engine').textContent='AI trên thiết bị · Câu hỏi được xử lý ngay trong trình duyệt.';btn.textContent='Hỏi trợ lý AI';}catch{}}setup();
form.onsubmit=async e=>{e.preventDefault();const s=q.value.trim();if(!s)return;out.hidden=false;btn.disabled=true;out.textContent='Đang tìm lời giải…';try{out.textContent=model?'AI trên thiết bị · Hãy kiểm tra lại kết quả.\n\n'+await model.prompt(s):lookup(s);}catch{out.textContent=lookup(s);}finally{btn.disabled=false;}};
document.querySelectorAll('#troly .samples button').forEach(b=>b.onclick=()=>{if(btn.disabled)return;q.value=b.textContent;form.requestSubmit();});
})();
W03END
sed -i 's|Trợ lý Toán rời rạc|Trợ lý học tập|g;s|trợ lý Toán rời rạc|trợ lý học tập|g' resources/views/study.blade.php
sed -i "s@'instructions'=>'.*',@'instructions'=>'Bạn là trợ lý học tập đa môn cho sinh viên. Tự nhận diện môn học từ câu hỏi, hỏi lại khi dữ kiện thiếu. Giải thích bằng tiếng Việt theo từng bước, kèm ví dụ và cách kiểm tra. Không bịa nguồn. Nêu rõ khi chưa chắc chắn.',@" routes/study.php
grep -q 'trợ lý học tập đa môn' routes/study.php
php -l routes/study.php
TUTOR10

RUN <<'DIAG12'
set -e
cat > /tmp/diag12.php <<'W03END'
<?php
$f='routes/study.php';$s=file_get_contents($f);
$start=strpos($s,"        return redirect('/assistant#troly')->withErrors(['question'=>'Trợ lý chưa trả lời được.");
if($start===false)throw new Exception('missing handler');
$end=strpos($s,"\n",$start);
$handler=<<<'HANDLER'
        $code=$response->json('error.code')?:$response->json('error.type');
        $hint=match(true){
          $code==='insufficient_quota'=>'OpenAI báo không đủ hạn mức API (insufficient_quota). Kiểm tra số dư và giới hạn sử dụng.',
          in_array($code,['api_key_spend_limit_exceeded','project_spend_limit_exceeded','organization_spend_limit_exceeded','billing_hard_limit_reached'],true)=>'Đã chạm giới hạn chi tiêu API.',
          $code==='model_not_found'=>'Dự án chưa truy cập được mô hình đã chọn.',
          $code==='invalid_api_key'=>'OpenAI không nhận khóa API (invalid_api_key).',
          $response->status()===401||$response->status()===403=>'OpenAI từ chối xác thực hoặc quyền gọi mô hình.',
          $response->status()===429=>'OpenAI đang giới hạn yêu cầu. Hãy thử lại sau.',
          default=>'Chưa nhận được câu trả lời từ OpenAI.'
        };
        return redirect('/assistant#troly')->withErrors(['question'=>$hint.' (HTTP '.$response->status().')'])->withInput($request->only('question'));
HANDLER;
file_put_contents($f,substr($s,0,$start).$handler.substr($s,$end));
W03END
php /tmp/diag12.php
php -l routes/study.php
rm /tmp/diag12.php
DIAG12

RUN <<'TURNS13'
set -e
cat > database/migrations/2026_12_13_000003_tutor_turns.php <<'W03END'
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\Schema;
return new class extends Migration {
 public function up(): void {Schema::create('tutor_turns',function($t){$t->id();$t->foreignId('account_id')->constrained('accounts')->cascadeOnDelete();$t->uuid('thread');$t->text('question');$t->longText('answer')->nullable();$t->string('provider',20);$t->string('state',32);$t->timestamps();$t->index(['account_id','thread','id']);});}
 public function down(): void {Schema::dropIfExists('tutor_turns');}
};
W03END
cat > resources/views/tutor.blade.php <<'W03END'
<section class="panel" id="troly"><h2>Trợ lý học tập</h2>
@if ($account?->role === 'buyer' && tutorProvider13())
@php
$provider=tutorProvider13();
$own=DB::table('tutor_turns')->where('account_id',$account->id);
$ids=(clone $own)->selectRaw('thread, MIN(id) as first_id, MAX(id) as last_id')->groupBy('thread')->orderByDesc('last_id')->get();
$titles=(clone $own)->whereIn('id',$ids->pluck('first_id'))->pluck('question','thread');
$active=request('chat');
if(!is_string($active)||!$titles->has($active)) $active=request()->boolean('new')?null:$ids->first()?->thread;
$turns=$active?(clone $own)->where('thread',$active)->orderBy('id')->get():collect();
@endphp
<div class="chatTools13"><select aria-label="Lịch sử trò chuyện" onchange="if(this.value)location.href='/assistant?chat='+this.value">
@if(!$active)<option value="">Cuộc trò chuyện mới</option>@endif
@foreach($ids as $item)<option value="{{ $item->thread }}" @selected($item->thread===$active)>{{ \Illuminate\Support\Str::limit($titles[$item->thread],45) }}</option>@endforeach
</select><a href="/assistant?new=1">＋ Chat mới</a></div>
<small class="privacy13">{{ $provider }} · Lưu theo tài khoản. Khi gửi, {{ $provider }} nhận câu hỏi và tối đa 10 lượt hỏi đáp gần nhất trong cuộc trò chuyện này. @if($provider==='Gemini')Google có thể dùng nội dung gói miễn phí để cải thiện sản phẩm.@endif Tránh gửi thông tin riêng tư.</small>
<div id="history13" role="log" aria-label="Nội dung hội thoại" tabindex="0">
@forelse($turns as $turn)
<div class="me13">{{ $turn->question }}</div>
<div class="ai13"><small>{{ $turn->provider }} · {{ \Carbon\Carbon::parse($turn->created_at,'UTC')->timezone('Asia/Ho_Chi_Minh')->format('H:i d/m') }}</small>
@if($turn->state==='ok')<div>{{ $turn->answer }}</div>
@else
<div>{{ ['quota'=>'Đã chạm giới hạn hoặc hết hạn mức API (429).','auth'=>'Dịch vụ chưa cấp quyền truy cập.','timeout'=>'Kết nối quá thời gian.','pending'=>'Chưa có phản hồi. Tải lại để cập nhật.'][$turn->state]??'Chưa nhận được phản hồi.' }} Câu hỏi đã được lưu.</div>
<button type="button" class="light reuse13">Dùng lại câu hỏi</button>
@endif</div>
@empty<div class="ai13">Bạn muốn học gì hôm nay? Có thể hỏi tiếp ngay trong cuộc trò chuyện này.</div>@endforelse
</div>
<form id="send13" class="write" method="post" action="/study/ask">@csrf
<input type="hidden" name="thread" value="{{ $active }}"><input type="hidden" name="provider" value="{{ $provider }}"><textarea id="question" aria-label="Tin nhắn" name="question" rows="2" maxlength="2000" required placeholder="Nhắn cho trợ lý…">{{ old('question') }}</textarea><button>Gửi</button></form>
<script>(()=>{const historyBox=document.getElementById('history13'),form=document.getElementById('send13'),q=document.getElementById('question');historyBox.scrollTop=historyBox.scrollHeight;document.querySelectorAll('.reuse13').forEach(b=>b.onclick=()=>{q.value=b.parentElement.previousElementSibling.textContent;q.focus()});q.onkeydown=e=>{if(e.key==='Enter'&&!e.shiftKey&&!e.isComposing&&e.target.matches(':focus')&&matchMedia('(pointer:fine)').matches){e.preventDefault();form.requestSubmit()}};form.onsubmit=()=>{if(!q.value.trim()||form.dataset.busy)return false;form.dataset.busy=1;const b=form.querySelector('button');b.disabled=true;b.textContent='Đang gửi…'};window.addEventListener('pageshow',e=>{if(e.persisted)location.reload()})})()</script>
@else
<a target="_top" href="/account">Đăng nhập tài khoản người mua để lưu hội thoại AI</a>
<p class="muted" id="engine">Tra cứu trên thiết bị · Chọn chủ đề hoặc nhập câu hỏi. Không dùng AI tạo sinh trong chế độ tra cứu.</p>
<div class="samples"><button type="button">Khóa chính và khóa ngoại</button><button type="button">KNN</button><button type="button">Naive Bayes</button><button type="button">Đệ quy</button><button type="button">Ngăn xếp và hàng đợi</button><button type="button">TCP và UDP</button><button type="button">Tiến trình và luồng</button><button type="button">Tìm kiếm nhị phân</button><button type="button">Quy nạp</button></div>
<form class="add" id="localTutor"><label for="question">Bạn đang vướng ở bước nào?</label><textarea id="question" maxlength="800" rows="3" required placeholder="Ví dụ: Khóa chính và khóa ngoại khác nhau thế nào?"></textarea><button id="askLocal" disabled>Tra cứu lời giải</button></form>
<div class="reply" role="status" id="answer" hidden></div>
<script src="/tutor-w03.js?v=multi10" defer></script>
@endif
</section>
W03END
cat > routes/tutor.php <<'W03END'
<?php
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\Str;
function tutorProvider13(){return config('study.gemini')?'Gemini':(config('study.key')?'OpenAI':'');}
Route::post('/study/ask',function(Request $request){
 $u=requireRole($request,'buyer');
 $data=$request->validate(['question'=>'required|string|max:2000','thread'=>'nullable|uuid','provider'=>'required|in:OpenAI,Gemini']);
 $provider=tutorProvider13();
 if($data['provider']!==$provider)return back()->withInput()->withErrors(['question'=>'Dịch vụ AI đã thay đổi. Vui lòng xem lại trước khi gửi.']);
 $mine=DB::table('tutor_turns')->where('account_id',$u->id);
 $thread=$data['thread']??null;
 if($thread)abort_unless((clone $mine)->where('thread',$thread)->exists(),404);
 $thread=$thread?:Str::uuid()->toString();
 $past=(clone $mine)->where('thread',$thread)->where('state','ok')->latest('id')->limit(10)->get()->reverse();
 $id=DB::table('tutor_turns')->insertGetId(['account_id'=>$u->id,'thread'=>$thread,'question'=>$data['question'],'state'=>'pending','provider'=>$provider,'created_at'=>now(),'updated_at'=>now()]);
 $prompt='Bạn là trợ lý học tập đa môn cho sinh viên. Tự nhận diện môn học từ câu hỏi, hỏi lại khi dữ kiện thiếu. Giải thích bằng tiếng Việt theo từng bước, kèm ví dụ và cách kiểm tra. Không bịa nguồn. Nêu rõ khi chưa chắc chắn. Hiểu các câu hỏi tiếp nối dựa trên lịch sử trò chuyện.';
 $state='error';$answer='';
 try{
  $client=Http::acceptJson()->connectTimeout(6)->timeout(35);
  if($provider==='Gemini'){
   $messages=[];
   foreach($past as $turn){$messages[]=['role'=>'user','parts'=>[['text'=>$turn->question]]];$messages[]=['role'=>'model','parts'=>[['text'=>$turn->answer]]];}
   $messages[]=['role'=>'user','parts'=>[['text'=>$data['question']]]];
   $response=$client->withHeaders(['x-goog-api-key'=>config('study.gemini')])->post('https://generativelanguage.googleapis.com/v1beta/models/'.rawurlencode(config('study.gemini_model')).':generateContent',['system_instruction'=>['parts'=>[['text'=>$prompt]]],'contents'=>$messages,'generationConfig'=>['maxOutputTokens'=>2048]]);
   $answer=collect($response->json('candidates.0.content.parts',[]))->reject(fn($p)=>!empty($p['thought']))->pluck('text')->implode("\n");
  }else{
   $messages=[];
   foreach($past as $turn){$messages[]=['role'=>'user','content'=>$turn->question];$messages[]=['role'=>'assistant','content'=>$turn->answer];}
   $messages[]=['role'=>'user','content'=>$data['question']];
   $response=$client->withToken(config('study.key'))->post('https://api.openai.com/v1/responses',['model'=>config('study.model'),'instructions'=>$prompt,'input'=>$messages,'max_output_tokens'=>900,'store'=>false]);
   $answer=collect($response->json('output',[]))->flatMap(fn($i)=>$i['content']??[])->where('type','output_text')->pluck('text')->implode("\n");
  }
  $state=match(true){$response->successful()&&trim($answer)!==''=>'ok',$response->status()===429=>'quota',in_array($response->status(),[401,403])=>'auth',default=>'error'};
 }catch(\Illuminate\Http\Client\ConnectionException $e){$state='timeout';}
 DB::table('tutor_turns')->where('id',$id)->where('account_id',$u->id)->update(['state'=>$state,'answer'=>$state==='ok'?$answer:null,'updated_at'=>now()]);
 return redirect('/assistant?chat='.$thread);
})->middleware('throttle:5,1')->block(45,8);
W03END
cat >> public/style.css <<'W03END'

.chatTools13{display:flex;gap:10px;align-items:center}.chatTools13 select{min-width:0;flex:1;width:0}.chatTools13 a{font-size:14px;font-weight:700;color:var(--accent)}.privacy13{display:block;line-height:1.4;margin:12px 0;font-size:12px}#history13{display:flex;flex-direction:column;overflow-y:auto;gap:12px;max-height:53dvh;min-height:180px;padding:12px 4px;margin:10px 0;border-block:1px solid var(--line);overscroll-behavior:contain}#history13>*{padding:11px 15px;max-width:90%;white-space:pre-wrap;overflow-wrap:anywhere;flex-shrink:0}.me13{background:var(--accent);color:var(--button-ink);align-self:end;border-radius:18px 18px 4px 18px}.ai13{align-self:start;background:color-mix(in srgb,var(--accent) 8%,var(--surface));border-radius:18px 18px 18px 4px;border:1px solid var(--line);line-height:1.55}.ai13 small{display:block;font-size:12px}.ai13 .reuse13{margin-top:7px;font-size:13px;padding:6px 10px}#send13{align-items:center}.mini #history13{max-height:calc(100dvh - 280px);min-height:95px}.mini #history13>*{font-size:14px}.mini #send13 textarea{font-size:15px}.mini #troly .ai13{white-space:normal}.ai13 div{white-space:pre-wrap}

W03END
sed -i '/^Route::post(.*study\/ask/,$d' routes/study.php
printf '\n%s\n' "require __DIR__.'/tutor.php';" >> routes/study.php
sed -i "/'key' => env/i\    'gemini'=>env('GEMINI_API_KEY'), 'gemini_model'=>env('GEMINI_MODEL','gemini-3.1-flash-lite')," config/study.php
grep -q GEMINI_API_KEY config/study.php
sed -i 's/style.css?v=rail9/style.css?v=chat13/g' resources/views/*.blade.php
php -l routes/study.php
php -l routes/tutor.php
php -l config/study.php
php -l database/migrations/2026_12_13_000003_tutor_turns.php
TURNS13

RUN <<'CATALOG15'
set -e
cat > database/migrations/2026_12_13_000004_sample_products.php <<'W03END'
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;
return new class extends Migration {
 public function up(): void {
 DB::transaction(function(){
 $rows=[
 [1,'Hệ cơ sở dữ liệu','Cơ sở dữ liệu','Giáo trình',1,89000,63000],
 [1,'Nhập môn lập trình C++','Lập trình','Giáo trình',2,92000,65000],
 [1,'Khai phá dữ liệu','Khai phá dữ liệu','Giáo trình',3,108000,79000],
 [1,'SQL thực hành','Cơ sở dữ liệu','Tham khảo',5,68000,45000],
 [1,'Cấu trúc dữ liệu và giải thuật','Cấu trúc dữ liệu và giải thuật','Giáo trình',6,99000,72000],
 [1,'Phân tích dữ liệu với Python','Khai phá dữ liệu','Tham khảo',7,95000,69000],
 [1,'Logic toán học','Toán rời rạc','Tham khảo',8,74000,49000],
 [2,'Sổ tay ghi chú thuật toán','Lập trình','Học cụ',null,28000,39000]
 ];
 foreach($rows as $i=>[$shop,$name,$course,$kind,$cover,$first,$second]){
 if(DB::table('products')->where('shop_id',$shop)->where('name',$name)->exists())continue;
 $id=DB::table('products')->insertGetId(['shop_id'=>$shop,'name'=>$name,'course'=>$course,'kind'=>$kind,'cover'=>$cover,'visible'=>true]);
 foreach([$first,$second] as $j=>$price)DB::table('variants')->insert(['product_id'=>$id,'sku'=>'W03-SAMPLE-'.$i.'-'.$j,'label'=>($shop===1?['Bản mới','Bản cũ']:['A6','A5'])[$j],'price'=>$price,'stock'=>$j?6:10]);
 }
 });
 }
 public function down(): void {
 DB::table('products')->whereIn('id',DB::table('variants')->where('sku','like','W03-SAMPLE-%')->select('product_id'))->update(['visible'=>false]);
 }
};
W03END
php -l database/migrations/2026_12_13_000004_sample_products.php
CATALOG15

RUN <<'MARKET16'
set -e
cat > database/migrations/2026_12_13_000005_exchange_market.php <<'W03END'
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;
return new class extends Migration {
public function up():void{
Schema::table('exchange_posts',function($t){$t->string('area')->default('Chưa cập nhật');$t->string('wear')->default('Đã dùng');$t->string('category')->default('Khác');$t->unsignedInteger('price')->nullable();$t->string('mode')->default('Đổi');$t->mediumText('photo')->nullable();});
Schema::create('exchange_deals',function($t){$t->id();$t->foreignId('post_id')->constrained('exchange_posts');$t->foreignId('buyer')->constrained('accounts');$t->string('meeting',240);$t->string('state')->default('waiting');$t->unsignedTinyInteger('stars')->nullable();$t->string('review',400)->nullable();$t->timestamps();$t->unique(['post_id','buyer']);});
foreach([['Đổi giáo trình C++ lấy sách Python','Giáo trình','Hòa Khánh','Đổi'],['Đổi máy tính khoa học lấy bàn phím USB','Điện tử','Liên Chiểu','Đổi'],['Chia sẻ bộ đề ôn SQL tự soạn','Tài liệu','Thanh Khê','Đổi'],['Đổi giá đỡ laptop lấy chuột không dây','Học cụ','Hòa Khánh','Đổi'],['Đổi sơ đồ ôn KNN và Naive Bayes','Tài liệu','Liên Chiểu','Đổi'],['Tặng bìa hồ sơ và giấy ghi chú','Học cụ','Thanh Khê','Tặng']] as [$title,$cat,$area,$mode])DB::table('exchange_posts')->where('title',$title)->where('body','like','%Tin mẫu W03%')->update(['area'=>$area,'category'=>$cat,'mode'=>$mode]);
$owner=DB::table('exchange_posts')->where('title','Đổi giáo trình C++ lấy sách Python')->where('body','like','%Tin mẫu W03%')->value('account_id');
if($owner)foreach([['SQL thực hành','Giáo trình',45000,'Hòa Khánh','Đã dùng','Có ghi chú ở chương JOIN, đủ các trang bài tập.'],['Bàn học gấp gọn','Đồ phòng trọ',95000,'Liên Chiểu','Như mới','Mặt bàn 60 × 40 cm, chân gập, phù hợp phòng trọ nhỏ.'],['Chuột không dây USB','Điện tử',65000,'Thanh Khê','Như mới','Có đầu thu USB, kèm một pin AA.'],['Xe đạp đi học','Xe đạp',480000,'Hòa Khánh','Đã dùng','Xe có giỏ phía trước và khóa dây, có thể chạy thử khi gặp.'],['Nhập môn lập trình C++','Giáo trình',55000,'Thanh Khê','Như mới','Sách sạch, bọc bìa, chưa ghi đáp án.'],['Đèn bàn học LED','Đồ phòng trọ',75000,'Liên Chiểu','Đã dùng','Ba mức sáng, dùng nguồn USB, có dây đi kèm.']] as [$title,$cat,$price,$area,$wear,$body]) DB::table('exchange_posts')->insert(['account_id'=>$owner,'title'=>$title,'category'=>$cat,'price'=>$price,'mode'=>'Bán','area'=>$area,'wear'=>$wear,'body'=>$body.' [Tin mẫu W03 · Không giao dịch thật]','kind'=>$cat==='Giáo trình'?'Tài liệu':'Đồ dùng','created_at'=>now(),'updated_at'=>now()]);
}
public function down():void{Schema::dropIfExists('exchange_deals');Schema::table('exchange_posts',fn($t)=>$t->dropColumn(['area','wear','category','price','mode','photo']));}
};
W03END
cat > resources/views/exchange.blade.php <<'W03END'
<!doctype html><html lang="vi"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Trao đổi tài liệu và đồ dùng · Học Liệu</title><script src="/theme.js"></script><link rel="stylesheet" href="/style.css?v=market16"></head><body>
@include('hlnav')
@include('rail9')
<main class="wrap exchange8">
<section class="panel intro8"><div><small>HỌC LIỆU · CỘNG ĐỒNG SINH VIÊN</small><h1>Chợ trao đổi sinh viên</h1><p>Mua bán, đổi hoặc tặng đồ dùng quanh trường. Nhắn riêng và hẹn gặp trực tiếp.</p></div>
@if(!$account)<a class="button" href="/account">Đăng nhập để đăng tin</a>@endif
</section>
@if(session('notice'))<p class="notice" role="status">{{ session('notice') }}</p>@endif
@if($errors->any())<p class="notice" role="alert">{{ $errors->first() }}</p>@endif
@if($account)
<details class="panel" @if($errors->has('title')||$errors->has('body')) open @endif><summary>＋ Đăng tin trao đổi</summary>
<form action="/exchange" enctype="multipart/form-data" method="post" class="add">@csrf
<label>Danh mục<select name="category"><option >Giáo trình</option><option >Tài liệu</option><option >Điện tử</option><option >Học cụ</option><option >Đồ phòng trọ</option><option >Xe đạp</option><option >Khác</option></select></label><label>Hình thức<select name="mode" onchange="this.form.elements.price.disabled=this.value!=='Bán'"><option >Bán</option><option >Đổi</option><option >Tặng</option></select></label><label>Giá bán (₫)<input name="price" type="number" required min="1000" max="100000000" placeholder="Chỉ áp dụng khi bán"></label><label>Khu vực<select name="area"><option >Hòa Khánh</option><option >Liên Chiểu</option><option >Thanh Khê</option><option >Hải Châu</option><option >Cẩm Lệ</option><option >Ngũ Hành Sơn</option><option >Sơn Trà</option><option >Khác</option></select></label><label>Tình trạng<select name="wear"><option >Đã dùng</option><option >Như mới</option><option >Mới</option></select></label><label>Ảnh món đồ · JPG, PNG, WebP tối đa 768 KB<input type="file" name="photo" accept="image/jpeg,image/png,image/webp"></label>
<label>Tiêu đề<input name="title" required maxlength="100" value="{{ old('title') }}" placeholder="Ví dụ: Đổi giáo trình Toán rời rạc lấy máy tính cầm tay"></label>
<label>Nội dung công khai<textarea name="body" minlength="5" maxlength="1000" rows="3" required placeholder="Mô tả tình trạng, món muốn đổi và khu vực gặp. Không ghi số điện thoại hay địa chỉ nhà.">{{ old('body') }}</textarea></label><button>Đăng tin</button></form></details>
@endif
<nav class="hlTabs"><a href="/exchange" class="{{ !request()->hasAny(['mine','inbox','deals','item','profile'])?'active':'' }}">Tất cả tin</a>
@if($account)<a href="/exchange?deals=1" class="{{ request()->boolean('deals')?'active':'' }}">Yêu cầu & lịch hẹn</a><a href="/exchange?mine=1" class="{{ request()->boolean('mine')?'active':'' }}">Tin của tôi</a><a href="/exchange?inbox=1" class="{{ request()->boolean('inbox')?'active':'' }}">Tin nhắn ({{ $notes->count() }})</a>@endif</nav>
@if($account && request()->boolean('deals'))
@include('deals16')
@elseif($account && request()->boolean('inbox'))
@forelse($notes as $conversation)
@php($last=$conversation->first())
@php($peer=$last->sender==$account->id?$last->recipient:$last->sender)
<section class="panel"><h3>{{ $last->title }} · Thành viên #{{ $peer }}</h3>
@foreach($conversation->reverse() as $n)
<p class="bubble"><strong>{{ $n->sender==$account->id?'Bạn':'Thành viên #'.$peer }}</strong> · {{ $n->body }}</p>
@endforeach
@if(!$last->closed)
<form class="write" method="post" action="/exchange/{{ $last->post_id }}/send">@csrf<input type="hidden" name="peer" value="{{ $peer }}"><input name="message" maxlength="600" required placeholder="Viết tin nhắn" aria-label="Trả lời"><button>Gửi</button></form>
@else<p>Đã kết thúc</p>@endif</section>
@empty<p class="panel">Bạn chưa có tin nhắn trao đổi.</p>@endforelse
@else
@if(request('profile'))
@include('profile16')
@endif
@if(!request('item'))
<form action="/exchange" class="search16">
@foreach(['mine','category','profile'] as $k)
@if(request($k))<input type="hidden" name="{{ $k }}" value="{{ request($k) }}">@endif
@endforeach
<label>Tìm món đồ<input name="q" type="search" maxlength="100" value="{{ request('q') }}" placeholder="Tên sách, đồ dùng…"></label><label>Khu vực<select name="area"><option value="">Mọi khu vực</option><option @selected(request('area')==='Hòa Khánh')>Hòa Khánh</option><option @selected(request('area')==='Liên Chiểu')>Liên Chiểu</option><option @selected(request('area')==='Thanh Khê')>Thanh Khê</option><option @selected(request('area')==='Hải Châu')>Hải Châu</option><option @selected(request('area')==='Cẩm Lệ')>Cẩm Lệ</option><option @selected(request('area')==='Ngũ Hành Sơn')>Ngũ Hành Sơn</option><option @selected(request('area')==='Sơn Trà')>Sơn Trà</option><option @selected(request('area')==='Khác')>Khác</option></select></label><label>Giá tối đa (₫)<input name="max" type="number" min="0" value="{{ request('max') }}" placeholder="Không giới hạn"></label><label>Hình thức<select name="mode"><option value="">Tất cả</option><option @selected(request('mode')==='Bán')>Bán</option><option @selected(request('mode')==='Đổi')>Đổi</option><option @selected(request('mode')==='Tặng')>Tặng</option></select></label><label>Sắp xếp<select name="sort"><option value="">Mới nhất</option><option value="asc" @selected(request('sort')==='asc')>Giá thấp trước</option><option value="desc" @selected(request('sort')==='desc')>Giá cao trước</option></select></label><button>Tìm tin</button></form>
<nav class="hlTabs"><a href="{{ request()->fullUrlWithoutQuery(['category','page']) }}" class="{{ !request('category')?'active':'' }}">Tất cả</a>
@foreach(['Giáo trình','Tài liệu','Điện tử','Học cụ','Đồ phòng trọ','Xe đạp','Khác'] as $cat)
<a href="{{ request()->fullUrlWithQuery(['category'=>$cat,'page'=>1]) }}" class="{{ request('category')===$cat?'active':'' }}">{{ $cat }}</a>
@endforeach</nav>
<div class="section-head"><h2>{{ request('mine')?'Tin của tôi':'Tin đang đăng' }}</h2><span>{{ $ads->total() }} tin</span><a href="/exchange">Xóa lọc</a></div>
@else<a href="/exchange">← Quay lại chợ</a>@endif
<div class="ads8 {{ request('item')?'single16':'' }}">
@forelse($ads as $ad)
<article class="panel ad16">
<a href="/exchange?item={{ $ad->id }}">@include('picture16')</a>
<div class="copy16"><small>{{ $ad->category }} · {{ $ad->area }} · {{ $ad->wear }}</small><h3>{{ $ad->title }}</h3><strong class="cost16">{{ $ad->mode==='Bán'?number_format($ad->price,0,',','.').' ₫':($ad->mode==='Đổi'?'Trao đổi':'Tặng miễn phí') }}</strong>
@if(!request('item')&&!request('mine'))
<a class="go16" href="/exchange?item={{ $ad->id }}">Xem chi tiết →</a>
@else
<p style="white-space:pre-line">{{ $ad->body }}</p><a href="/exchange?profile={{ $ad->account_id }}">Hồ sơ người đăng · #{{ $ad->account_id }}</a><p>Hẹn gặp trực tiếp tại nơi công cộng. Đây là môi trường thử nghiệm.</p>
@if($ad->closed)<strong>Đã kết thúc</strong>
@elseif(!$account)<a class="go16" href="/account">Đăng nhập để gửi yêu cầu</a>
@elseif($ad->account_id==$account->id)
@if($ad->held)<a href="/exchange?deals=1">Quản lý lịch hẹn</a>@else<form method="post" action="/exchange/{{ $ad->id }}/close">@csrf<button class="light">Kết thúc trao đổi</button></form>@endif
@else
@if(!$ad->held)
@if(DB::table('exchange_deals')->where('post_id',$ad->id)->where('buyer',$account->id)->exists())<a href="/exchange?deals=1">Xem yêu cầu của tôi</a>
@else
<form method="post" action="/exchange/deal/{{ $ad->id }}/request" class="add">@csrf<label>Đề xuất thời gian và nơi gặp<textarea name="meeting" placeholder="Ví dụ 15h thứ Sáu tại thư viện trường" minlength="5" maxlength="240" required></textarea></label><button>Gửi yêu cầu</button></form>
@endif
@endif
<details><summary>Nhắn riêng</summary><form class="add" method="post" action="/exchange/{{ $ad->id }}/send">@csrf<textarea aria-label="Tin nhắn riêng" name="message" maxlength="600" required placeholder="Bạn muốn trao đổi thế nào?"></textarea><button>Gửi tin</button></form></details>
@endif
@endif
</div></article>

@empty
<section class="panel empty8"><svg aria-hidden="true" width="40" height="40" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M12 6Q7 2 2 5v14q5-3 10 1 5-4 10-1V5q-5-3-10 1v14"/></svg><h2>{{ request()->filled('q')||request()->hasAny(['category','mode','area','max'])?'Chưa tìm thấy tin phù hợp':'Chưa có tin trao đổi' }}</h2><p>{{ $account?'Mở mục Đăng tin trao đổi để chia sẻ món bạn có.':'Đăng nhập để chia sẻ tài liệu hoặc đồ dùng của bạn.' }}</p></section>
@endforelse</div>
<nav class="hlTabs">@if($ads->previousPageUrl())<a href="{{ $ads->previousPageUrl() }}">Trang trước</a>@endif @if($ads->nextPageUrl())<a href="{{ $ads->nextPageUrl() }}">Trang sau</a>@endif</nav>
@endif
</main></div>
@include('hldock')
</body></html>
W03END
cat > resources/views/deals16.blade.php <<'W03END'
@php
$deals=DB::table('exchange_deals as d')->join('exchange_posts as p','p.id','=','d.post_id')->where(fn($q)=>$q->where('p.account_id',$account->id)->orWhere('d.buyer',$account->id))->select('d.*','p.title','p.account_id')->orderByDesc('d.id')->get();
@endphp
@forelse($deals as $d)
<section class="panel"><small>{{ $d->buyer==$account->id?'Đã gửi':'Nhận từ thành viên #'.$d->buyer }}</small><h3>{{ $d->title }}</h3><p>{{ $d->meeting }}</p><strong>{{ ['waiting'=>'Chờ xác nhận','accepted'=>'Đã hẹn','done'=>'Đã hoàn tất','cancelled'=>'Đã hủy'][$d->state] }}</strong>
<div class="line">
@if($d->account_id==$account->id && in_array($d->state,['waiting','accepted']))
<form method="post" action="/exchange/deal/{{ $d->post_id }}/{{ $d->state==='waiting'?'accept':'finish' }}">@csrf<input type="hidden" name="deal" value="{{ $d->id }}"><button>{{ $d->state==='waiting'?'Chấp nhận':'Xác nhận đã giao' }}</button></form>
@endif
@if(in_array($d->state,['waiting','accepted']))
<form method="post" action="/exchange/deal/{{ $d->post_id }}/cancel">@csrf<input type="hidden" name="deal" value="{{ $d->id }}"><button class="light">{{ $d->state==='waiting'&&$d->account_id==$account->id?'Từ chối':'Hủy yêu cầu' }}</button></form>
@elseif($d->stars)<p>★ {{ $d->stars }}/5 · {{ $d->review }}</p>
@elseif($d->state==='done'&&$d->buyer==$account->id)
<form class="add" method="post" action="/exchange/deal/{{ $d->post_id }}/review">@csrf<input type="hidden" name="deal" value="{{ $d->id }}"><label>Số sao<select name="stars"><option>5</option><option>4</option><option>3</option><option>2</option><option>1</option></select></label><label>Nhận xét công khai<input name="review" required maxlength="400"></label><button>Đánh giá người đăng</button></form>
@endif</div></section>
@empty<p class="panel">Chưa có yêu cầu. Chọn một tin để đề xuất cuộc hẹn.</p>@endforelse
W03END
cat > resources/views/profile16.blade.php <<'W03END'
@php
$feedback=DB::table('exchange_deals as d')->join('exchange_posts as p','d.post_id','=','p.id')->where('p.account_id',request()->integer('profile'))->where('d.state','done')->whereNotNull('d.stars')->select('d.stars','d.review','p.title')->get();
@endphp
<section class="panel"><h2>Hồ sơ thành viên #{{ request()->integer('profile') }}</h2><h3>Đánh giá sau giao dịch</h3>@forelse($feedback as $fb)<p>★ {{ $fb->stars }}/5 · {{ $fb->title }} · {{ $fb->review }}</p>@empty<p>Chưa có đánh giá.</p>@endforelse</section>
W03END
cat > resources/views/picture16.blade.php <<'W03END'
<div class="pic16">
@if($ad->photo)<img src="{{ $ad->photo }}" alt="{{ $ad->title }}" loading="lazy">
@elseif(in_array($ad->title,['SQL thực hành','Nhập môn lập trình C++']))<span class="textbook" style="background-position:94% {{ $ad->title==='SQL thực hành'?'49.77%':'2.46%' }}"></span>
@else
<svg role="img" aria-label="Minh họa {{ $ad->category }}" width="100" height="100" viewBox="0 0 48 48" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="{{ match(true){str_contains($ad->title,'laptop')=>'M6 5h36v26H6zM2 36h44l-3 4H5zM20 36h8',str_contains($ad->title,'Chuột')=>'M15 18a9 9 0 0 1 18 0v12a9 9 0 0 1-18 0zM15 22h18M24 10v7',str_contains($ad->title,'Bàn học')=>'M3 16h42v6H3zM9 22l-3 20M39 22l3 20M12 22l24 19',str_contains($ad->title,'Đèn')=>'M18 42h22M29 42L15 24 27 10M22 7l13 5 5 12-18-7zM33 25l-3 6M40 27l2 4',str_contains($ad->title,'Xe đạp')=>'M17 33a7 7 0 1 1-14 0 7 7 0 1 1 14 0M45 33a7 7 0 1 1-14 0 7 7 0 1 1 14 0M10 33l8-14 6 14H10l20-14 8 14-10-22h6M14 16h8',str_contains($ad->title,'máy tính')=>'M10 4h28v40H10zM15 10h18v9H15zM16 26h2m5 0h2m5 0h2M16 32h2m5 0h2m5 0h2M16 38h2m5 0h2m5 0h2',str_contains($ad->title,'Tặng')=>'M4 13h16l4 5h20v22H4zM9 12V7h29v10',default=>'M9 7h30v35H9zM15 16h18M15 23h18M15 30h10M5 14h7M5 22h7M5 30h7' } }}"/></svg>
@endif
<span class="flag16">{{ $ad->closed?'Đã kết thúc':($ad->held?'Đã hẹn':($ad->mode==='Bán'?'Đang bán':$ad->mode)) }}</span></div>
W03END
cat >> public/style.css <<'W03END'

.search16{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,145px),1fr));align-items:end;gap:10px;border:1px solid var(--line);border-radius:18px;padding:15px;background:var(--surface)}.search16 label{display:grid;gap:6px;font-size:14px}.search16 :is(input,select,button){width:100%;height:44px;min-width:0;padding:8px;font-size:15px}.exchange8 .hlTabs{flex-wrap:wrap;gap:7px}.exchange8 .hlTabs a{font-size:14px;padding:8px 13px}.exchange8 .ads8{grid-template-columns:repeat(auto-fill,minmax(min(100%,265px),1fr));gap:16px}.exchange8 .ads8 .ad16{padding:0;overflow:hidden;display:flex;flex-direction:column}.ad16 .copy16{padding:17px;display:flex;gap:12px;flex-direction:column;flex:1;min-width:0}.copy16 h3,.copy16 p{margin:0}.pic16{display:grid;place-items:center;position:relative;min-height:176px;background:linear-gradient(140deg,#d3f5f1,#93cddd);color:#145c73}.ad16:nth-child(3n+2) .pic16{background:linear-gradient(135deg,#fff1d7,#ffd4af);color:#9a4d26}.ad16:nth-child(3n) .pic16{background:linear-gradient(135deg,#efebff,#c5c6ef);color:#4c4889}.pic16 img{display:block;width:100%;height:200px;object-fit:cover}.pic16 .textbook{height:155px;aspect-ratio:4/5;background:url(/textbooks.png) no-repeat;background-size:391.875% 313.5%;filter:drop-shadow(3px 5px 6px #00102045)}.flag16{position:absolute;top:10px;left:10px;padding:4px 10px;font-size:12px;font-weight:700;border-radius:14px;background:#073d50;color:white}.cost16{font-size:22px;color:var(--accent)}.copy16 a.go16{display:block;text-decoration:none;border-radius:12px;background:var(--accent);color:var(--button-ink);text-align:center;padding:10px;margin-top:auto;font-weight:700}.exchange8 .ads8.single16{grid-template-columns:1fr;margin-top:15px}.exchange8 .single16 .ad16{display:grid;grid-template-columns:40% minmax(0,1fr)}.single16 .pic16{height:100%;min-height:300px}.single16 img{height:auto;object-fit:contain}.single16 .textbook{height:auto;width:68%}.exchange8 details .add{gap:12px}.exchange8 .ad16 .copy16 summary{margin:8px 0}.exchange8 .ad16:hover{border-color:var(--accent)}@media(max-width:780px){.exchange8 .single16 .ad16{display:flex}.single16 .pic16{min-height:200px}.single16 .textbook{width:140px}.exchange8 .hlTabs a{font-size:13px}}

W03END
sed -i '/^Route::get(.*exchange.*function(Request/,/throttle:15,1/d' routes/web.php
cat >> routes/web.php <<'W03END'

Route::get('/exchange',function(Request $request){
 $account=account($request);
 $filter=$request->validate(['kind'=>'nullable|in:Tài liệu,Đồ dùng','q'=>'nullable|string|max:100']) ;
 $list=DB::table('exchange_posts')->addSelect('exchange_posts.*')->selectSub(DB::table('exchange_deals')->selectRaw('count(*)')->whereColumn('post_id','exchange_posts.id')->where('state','accepted'),'held');
 $r=$request->validate(['area'=>'nullable|string|max:80','category'=>'nullable|string|max:60','mode'=>'nullable|in:Bán,Đổi,Tặng','max'=>'nullable|integer|min:0','item'=>'nullable|integer','profile'=>'nullable|integer']);
 foreach(['area','category','mode','item','profile'] as $k)if(!empty($r[$k]))$list->where(['item'=>'id','profile'=>'account_id'][$k]??$k,$r[$k]);
 if(isset($r['max']))$list->where(fn($q)=>$q->where('price','<=',$r['max'])->orWhere('mode','Tặng'));
 if(in_array($request->query('sort'),['asc','desc'],true))$list->orderByRaw('CASE WHEN price IS NULL THEN 1 ELSE 0 END')->orderBy('price',$request->query('sort'));
 if($request->boolean('mine')){if(!$account)return redirect('/account');$list->where('account_id',$account->id);}else $list->where('closed',false);
 if(!empty($filter['kind']))$list->where('kind',$filter['kind']);
 if(!empty($filter['q']))$list->where('title','like','%'.$filter['q'].'%');
 $ads=$list->orderByDesc('id')->paginate(12)->withQueryString();
 $notes=$account?DB::table('exchange_notes as n')->join('exchange_posts as p','n.post_id','=','p.id')->where(function($q)use($account){$q->where('n.sender',$account->id)->orWhere('n.recipient',$account->id);})->select('n.*','p.title','p.closed','p.account_id')->orderByDesc('n.id')->limit(100)->get()->groupBy(fn($n)=>$n->post_id.'-'.($n->sender==$account->id?$n->recipient:$n->sender)):collect();
 return view('exchange',compact('account','ads','notes'));
});
Route::post('/exchange',function(Request $request){
 $u=account($request);abort_unless($u,403);
 $data=$request->validate(['title'=>'required|string|max:100','category'=>'required|in:Giáo trình,Tài liệu,Điện tử,Học cụ,Đồ phòng trọ,Xe đạp,Khác','mode'=>'required|in:Bán,Đổi,Tặng','price'=>'nullable|required_if:mode,Bán|integer|min:1000|max:100000000','area'=>'required|in:Hòa Khánh,Liên Chiểu,Thanh Khê,Hải Châu,Cẩm Lệ,Ngũ Hành Sơn,Sơn Trà,Khác','wear'=>'required|in:Mới,Như mới,Đã dùng','body'=>'required|string|min:5|max:1000']);
 $data['kind']=in_array($data['category'],['Giáo trình','Tài liệu'])?'Tài liệu':'Đồ dùng';
 if($data['mode']!=='Bán')$data['price']=$data['mode']==='Tặng'?0:null;
 $request->validate(['photo'=>'nullable|file|mimes:jpeg,png,webp|max:768']);
 if($file=$request->file('photo')){$mime=$file->getMimeType();abort_unless(in_array($mime,['image/jpeg','image/png','image/webp']),422);$data['photo']='data:'.$mime.';base64,'.base64_encode(file_get_contents($file->getRealPath()));}
 DB::table('exchange_posts')->insert($data+['account_id'=>$u->id,'created_at'=>now(),'updated_at'=>now()]);return redirect('/exchange')->with('notice','Đã đăng tin trao đổi.');
})->middleware('throttle:6,1');
Route::post('/exchange/{id}/close',function(Request $request,int $id){
 $u=account($request);abort_unless($u,403);DB::transaction(function()use($id,$u){$p=DB::table('exchange_posts')->where('account_id',$u->id)->lockForUpdate()->find($id);abort_unless($p,403);$d=DB::table('exchange_deals')->where('post_id',$id);if((clone $d)->where('state','accepted')->exists())throw Illuminate\Validation\ValidationException::withMessages(['deal'=>'Hãy hoàn tất hoặc hủy lịch hẹn trước.']);$d->where('state','waiting')->update(['state'=>'cancelled']);DB::table('exchange_posts')->where('id',$id)->update(['closed'=>true]);});return redirect('/exchange?mine=1');
});
Route::post('/exchange/{id}/send',function(Request $request,int $id){
 $u=account($request);abort_unless($u,403);$data=$request->validate(['message'=>'required|string|max:600','peer'=>'nullable|integer']);
 DB::transaction(function()use($u,$id,$data){
 $post=DB::table('exchange_posts')->where('id',$id)->lockForUpdate()->first();abort_unless($post,404);
 if($post->closed)throw \Illuminate\Validation\ValidationException::withMessages(['message'=>'Tin này đã kết thúc.']);
 $to=$post->account_id;
 if($to==$u->id){$to=$data['peer']??0;abort_unless(DB::table('exchange_notes')->where('post_id',$id)->where('sender',$to)->where('recipient',$u->id)->exists(),403);}
 DB::table('exchange_notes')->insert(['post_id'=>$id,'sender'=>$u->id,'recipient'=>$to,'body'=>$data['message'],'created_at'=>now(),'updated_at'=>now()]);
 });return redirect('/exchange?inbox=1')->with('notice','Đã gửi tin nhắn.');
})->middleware('throttle:15,1');
Route::post('/exchange/deal/{id}/{action}',function(Request $r,int $id,string $action){
 $u=account($r);abort_unless($u,403);
 DB::transaction(function()use($u,$r,$id,$action){
 $p=DB::table('exchange_posts')->lockForUpdate()->find($id);abort_unless($p,404);
 $deals=DB::table('exchange_deals')->where('post_id',$id);
 $busy=(clone $deals)->where('state','accepted')->exists();
 if($action==='request'){
 abort_if($p->closed||$busy||$p->account_id==$u->id,403);
 $m=$r->validate(['meeting'=>'required|string|min:5|max:240']);
 if(!(clone $deals)->where('buyer',$u->id)->exists())$deals->insert($m+['post_id'=>$id,'buyer'=>$u->id,'created_at'=>now(),'updated_at'=>now()]);return;
 }
 $d=(clone $deals)->where('id',$r->integer('deal'))->first();abort_unless($d,404);
 $row=(clone $deals)->where('id',$d->id);
 if($action==='review'){abort_unless($u->id==$d->buyer&&$d->state==='done'&&!$d->stars,403);$row->update($r->validate(['stars'=>'required|integer|between:1,5','review'=>'required|string|max:400']));return;}
 abort_if($p->closed,409);
 if($action==='cancel'){abort_unless(in_array($u->id,[$p->account_id,$d->buyer])&&in_array($d->state,['waiting','accepted']),403);$row->update(['state'=>'cancelled']);return;}
 abort_unless($u->id==$p->account_id,403);
 if($action==='accept'&&!$busy&&$d->state==='waiting'){$row->update(['state'=>'accepted']);return;}
 if($action==='finish'&&$d->state==='accepted'){$row->update(['state'=>'done']);$deals->where('state','waiting')->update(['state'=>'cancelled']);DB::table('exchange_posts')->where('id',$id)->update(['closed'=>true]);return;}
 abort(409);
 });return redirect('/exchange?deals=1');
})->middleware('throttle:20,1');
W03END
php -l routes/web.php
php -l database/migrations/2026_12_13_000005_exchange_market.php
MARKET16

RUN <<'SORT16'
set -e
cat > /tmp/sort16.php <<'W03END'
<?php
$f='routes/web.php';$s=file_get_contents($f);
$s=str_replace("->orderByRaw('CASE WHEN price IS NULL THEN 1 ELSE 0 END')->orderBy('price',\$request->query('sort'))", "->orderByRaw(\"CASE WHEN mode='Đổi' THEN 1 ELSE 0 END\")->orderByRaw(\"COALESCE(price,0) \".(\$request->query('sort')==='asc'?'ASC':'DESC'))",$s);
$s=str_replace(' if(!(clone $deals)->where(\'buyer\',$u->id)->exists())', <<<'RETRY'
 $prior=(clone $deals)->where('buyer',$u->id)->first();
 if($prior && $prior->state==='cancelled')$deals->where('id',$prior->id)->update($m+['state'=>'waiting','updated_at'=>now()]);
 if(!$prior)
RETRY,$s);
file_put_contents($f,$s);
$f='resources/views/exchange.blade.php';$s=file_get_contents($f);file_put_contents($f,str_replace("->where('buyer',\$account->id)->exists()","->where('buyer',\$account->id)->where('state','!=','cancelled')->exists()",$s));
W03END
php /tmp/sort16.php && php -l routes/web.php && rm /tmp/sort16.php
SORT16

RUN <<'LESSONS17'
set -e
cat > database/migrations/2026_12_13_000006_sample_lessons.php <<'W03END'
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;
return new class extends Migration {
 public function up():void{DB::transaction(function(){
 $teacher=DB::table('accounts')->insertGetId(['email'=>'class-demo-'.bin2hex(random_bytes(6)).'@example.test','role'=>'teacher','password'=>password_hash(bin2hex(random_bytes(32)),PASSWORD_DEFAULT),'active'=>false]);
 foreach([['Toán rời rạc · Quy nạp và quan hệ tương đương','2026-12-15 19:00',25,'demo:w03-0'],
['Cơ sở dữ liệu · Viết truy vấn SQL với JOIN và GROUP BY','2026-12-17 19:30',20,'demo:w03-1'],
['Khai phá dữ liệu · Phân lớp bằng KNN và Naive Bayes','2026-12-20 09:00',30,'demo:w03-2'],
['Lập trình C++ · Hàm đệ quy và bài toán tìm kiếm','2026-12-23 19:00',24,'demo:w03-3'],
['Cấu trúc dữ liệu · Ngăn xếp, hàng đợi và duyệt đồ thị','2026-12-26 19:30',20,'demo:w03-4'],
['Mạng máy tính · Chia mạng con IPv4 và tính số host','2026-12-28 19:00',25,'demo:w03-5'] ] as [$title,$date,$capacity,$key]){
 DB::table('lessons')->insert(['account_id'=>$teacher,'title'=>$title,'starts_at'=>\Carbon\CarbonImmutable::parse($date,'Asia/Ho_Chi_Minh')->utc()->format('Y-m-d H:i:s'),'capacity'=>$capacity,'meeting_url'=>$key]);
 }
 });}
 public function down():void{DB::table('lessons')->where('meeting_url','like','demo:w03-%')->whereNotIn('id',DB::table('lesson_bookings')->select('lesson_id'))->delete();}
};
W03END
cat > resources/views/classes17.blade.php <<'W03END'
@php
$tasks=['demo:w03-0'=>['Vì sao quan hệ cùng số dư khi chia cho 3 là quan hệ tương đương?','Hai số có cùng số dư khi hiệu của chúng chia hết cho 3. Xét lần lượt hiệu a − a, b − a và tổng (a − b) + (b − c).'],
'demo:w03-1'=>['Làm sao đếm số đơn của từng khách, kể cả khách chưa có đơn?','Dùng LEFT JOIN từ khách hàng sang đơn hàng, nhóm theo mã khách rồi đếm COUNT(don.id).'],
'demo:w03-2'=>['Với k = 3, ba láng giềng gần nhất có nhãn A, B, A. KNN không trọng số dự đoán lớp nào?','Lớp A được 2 trong 3 phiếu. Thử thay k và quan sát dự đoán.'],
'demo:w03-3'=>['Viết hàm tính giai thừa của một số nguyên không âm.','Đặt điều kiện dừng 0! = 1, sau đó dùng n! = n × (n − 1)!.'],
'demo:w03-4'=>['Vì sao duyệt BFS dùng hàng đợi?','Phần tử vào trước được lấy ra trước, nên các đỉnh được mở rộng theo từng lớp khoảng cách.'],
'demo:w03-5'=>['Một mạng IPv4 /26 thông thường có bao nhiêu địa chỉ host dùng được?','Có 6 bit host nên có 64 địa chỉ. Trừ địa chỉ mạng và quảng bá còn 62.']];
$counts=DB::table('lesson_bookings')->whereIn('lesson_id',$lessons->pluck('id'))->selectRaw('lesson_id,count(*) as booked')->groupBy('lesson_id')->pluck('booked','lesson_id');
@endphp
<p class="muted">Giờ Việt Nam · Lớp mẫu có bài tập tự luyện sau khi đăng ký, không có phòng họp trực tuyến.</p>
<div class="classes17">
@forelse($lessons as $lesson)
@php
$start=\Carbon\CarbonImmutable::parse($lesson->starts_at,'UTC')->setTimezone('Asia/Ho_Chi_Minh');
$left=max(0,$lesson->capacity-($counts[$lesson->id]??0));
$task=$tasks[$lesson->meeting_url]??null;
$joined=in_array($lesson->id,$bookings);
@endphp
<article class="class17"><div class="when17"><b>{{ $start->format('d/m') }}</b><strong>{{ $start->format('H:i') }}</strong><small>{{ $task?'Lớp mẫu':'Google Meet' }}</small></div>
<h3>{{ $lesson->title }}</h3><p>Còn {{ $left }}/{{ $lesson->capacity }} chỗ</p>
@if($joined || $account?->id===$lesson->account_id)
@if($task)<strong>✓ Đã đăng ký</strong><details><summary>Bài tập tự luyện</summary><p>{{ $task[0] }}</p><details><summary>Xem gợi ý</summary><p>{{ $task[1] }}</p></details></details>
@else<a href="{{ $lesson->meeting_url }}" rel="noopener" target="_blank">Mở Google Meet</a>@endif
@elseif(!$left)<strong>Đã đủ chỗ</strong>
@elseif($account?->role==='buyer')<form method="post" action="/study/lessons/{{ $lesson->id }}/book">@csrf<button>Đăng ký miễn phí</button></form>
@elseif(!$account)<a href="/account">Đăng nhập để đăng ký →</a>
@endif
</article>
@empty<p>Chưa có buổi học sắp tới.</p>@endforelse
</div>
W03END
cat >> public/style.css <<'W03END'

.classes17{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,270px),1fr));gap:16px;margin-top:18px}.class17{display:flex;flex-direction:column;gap:13px;padding:18px;border:1px solid var(--line);border-radius:17px;background:color-mix(in srgb,var(--accent) 5%,var(--surface));overflow-wrap:anywhere;min-width:0}.class17 h3,.class17 p{margin:0}.class17>p{margin-bottom:auto;color:var(--muted)}.class17 button{width:100%}.class17 summary,.class17>a,.class17>strong{color:var(--accent);font-weight:650;cursor:pointer}.class17 details p{margin:9px 0}.when17{display:flex;align-items:center;gap:10px;flex-wrap:wrap}.when17 b{padding:8px 11px;background:#d6f7f1;color:#07564c;border-radius:12px}.class17:nth-child(3n+2) b{background:#ede4ff;color:#553a91}.class17:nth-child(3n) b{background:#ffe4ca;color:#863c11}.when17 small{margin-left:auto}

W03END
sed -i "s/TOÁN RỜI RẠC/HỌC LIỆU · LỊCH HỌC/;s/style.css?v=chat13/style.css?v=lessons17/" resources/views/study.blade.php
sed -i "/^@forelse .*lessons as /,/^@empty .*@endforelse/c@include('classes17')" resources/views/study.blade.php
grep -q "@include('classes17')" resources/views/study.blade.php
php -l database/migrations/2026_12_13_000006_sample_lessons.php
LESSONS17

RUN <<'MEET18'
set -e
cat > resources/views/classes17.blade.php <<'W03END'
@php
$tasks=['demo:w03-0'=>['Vì sao quan hệ cùng số dư khi chia cho 3 là quan hệ tương đương?','Hai số có cùng số dư khi hiệu của chúng chia hết cho 3. Xét lần lượt hiệu a − a, b − a và tổng (a − b) + (b − c).'],
'demo:w03-1'=>['Làm sao đếm số đơn của từng khách, kể cả khách chưa có đơn?','Dùng LEFT JOIN từ khách hàng sang đơn hàng, nhóm theo mã khách rồi đếm COUNT(don.id).'],
'demo:w03-2'=>['Với k = 3, ba láng giềng gần nhất có nhãn A, B, A. KNN không trọng số dự đoán lớp nào?','Lớp A được 2 trong 3 phiếu. Thử thay k và quan sát dự đoán.'],
'demo:w03-3'=>['Viết hàm tính giai thừa của một số nguyên không âm.','Đặt điều kiện dừng 0! = 1, sau đó dùng n! = n × (n − 1)!.'],
'demo:w03-4'=>['Vì sao duyệt BFS dùng hàng đợi?','Phần tử vào trước được lấy ra trước, nên các đỉnh được mở rộng theo từng lớp khoảng cách.'],
'demo:w03-5'=>['Một mạng IPv4 /26 thông thường có bao nhiêu địa chỉ host dùng được?','Có 6 bit host nên có 64 địa chỉ. Trừ địa chỉ mạng và quảng bá còn 62.']];
$counts=DB::table('lesson_bookings')->whereIn('lesson_id',$lessons->pluck('id'))->selectRaw('lesson_id,count(*) as booked')->groupBy('lesson_id')->pluck('booked','lesson_id');
@endphp
<p class="muted">Giờ Việt Nam · Đăng ký để mở phòng Google Meet. Các buổi thực hành có bài tập tự luyện.</p>
<div class="classes17">
@forelse($lessons as $lesson)
@php
$start=\Carbon\CarbonImmutable::parse($lesson->starts_at,'UTC')->setTimezone('Asia/Ho_Chi_Minh');
$left=max(0,$lesson->capacity-($counts[$lesson->id]??0));
$task=$tasks[$lesson->meeting_url]??null;
$code=explode(',',(string)config('study.rooms'))[(int)substr($lesson->meeting_url,9)]??'';
$meet=$task?(preg_match('/^[a-z]{3}-[a-z]{4}-[a-z]{3}$/D',$code)?'https://meet.google.com/'.$code:null):$lesson->meeting_url;
$joined=in_array($lesson->id,$bookings);
@endphp
<article class="class17"><div class="when17"><b>{{ $start->format('d/m') }}</b><strong>{{ $start->format('H:i') }}</strong><small>{{ $meet?'Google Meet':'Tự luyện' }}</small></div>
<h3>{{ $lesson->title }}</h3><p>Còn {{ $left }}/{{ $lesson->capacity }} chỗ</p>
@if($joined || $account?->id===$lesson->account_id)
@if($meet)<a class="join18" href="{{ $meet }}" target="_blank" rel="noopener noreferrer">Vào lớp Google Meet ↗</a>@endif
@if($task)<strong>✓ Đã đăng ký</strong><details><summary>Bài tập tự luyện</summary><p>{{ $task[0] }}</p><details><summary>Xem gợi ý</summary><p>{{ $task[1] }}</p></details></details>
@endif
@elseif(!$left)<strong>Đã đủ chỗ</strong>
@elseif($account?->role==='buyer')<form method="post" action="/study/lessons/{{ $lesson->id }}/book">@csrf<button>Đăng ký miễn phí</button></form>
@elseif(!$account)<a href="/account">Đăng nhập để đăng ký →</a>
@endif
</article>
@empty<p>Chưa có buổi học sắp tới.</p>@endforelse
</div>
W03END
sed -i "/'key' => env/i\    'rooms'=>env('W03_MEET_ROOMS','')," config/study.php
sed -i "s/where('starts_at','>',now())/where('starts_at','>',now()->subHour())/" routes/study.php
sed -i 's/style.css?v=lessons17/style.css?v=meet18/g' resources/views/study.blade.php
echo '.panel .class17 a.join18{background:var(--accent);color:var(--button-ink);padding:12px;border-radius:12px;text-align:center;text-decoration:none}' >> public/style.css
grep -q W03_MEET_ROOMS config/study.php
php -l config/study.php
php -l routes/study.php
MEET18

RUN sed -i '/^@elseif(!$left)/i @elseif($start->isPast())<strong>Đang diễn ra · Đã đóng đăng ký</strong>' resources/views/classes17.blade.php

RUN <<'CLASS19'
set -e
cat > database/migrations/2026_12_13_000007_classrooms.php <<'W03END'
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\Schema;
return new class extends Migration{
public function up():void{
Schema::create('class_lines',function($t){$t->id();$t->foreignId('lesson_id')->constrained('lessons')->cascadeOnDelete();$t->foreignId('sender')->constrained('accounts');$t->foreignId('recipient')->nullable()->constrained('accounts');$t->text('body');$t->timestamps();$t->index(['lesson_id','recipient','id']);});
Schema::create('class_files',function($t){$t->id();$t->foreignId('lesson_id')->constrained('lessons')->cascadeOnDelete();$t->string('title');$t->mediumText('payload');$t->timestamps();});
}
public function down():void{Schema::dropIfExists('class_files');Schema::dropIfExists('class_lines');}
};
W03END
cat > resources/notes19.php <<'W03END'
<?php return [
'demo:w03-0'=>['Quy nạp gồm bước cơ sở và bước chuyển từ k sang k + 1. Quan hệ tương đương phải phản xạ, đối xứng và bắc cầu.','Chứng minh 1 + … + n = n(n+1)/2. Khi n = 1 hai vế bằng 1. Giả sử đúng tại k, cộng k+1 vào hai vế được k(k+1)/2 + k+1 = (k+1)(k+2)/2.','Vì sao quan hệ cùng số dư khi chia cho 3 là quan hệ tương đương?','Hai số có cùng số dư khi hiệu của chúng chia hết cho 3. Xét lần lượt hiệu a − a, b − a và tổng (a − b) + (b − c).','Tự chứng minh tổng n số lẻ đầu tiên bằng n².'],
'demo:w03-1'=>['INNER JOIN chỉ giữ dòng khớp. LEFT JOIN giữ mọi dòng bên trái. WHERE lọc trước khi gom nhóm, HAVING lọc các nhóm đã tính.','SELECT k.id, COUNT(d.id) AS so_don FROM Khach k LEFT JOIN Don d ON d.khach_id = k.id GROUP BY k.id;
Nếu khách chưa đặt hàng thì d.id là NULL. COUNT(d.id) cho 0, còn COUNT(*) cho 1.','Làm sao đếm số đơn của từng khách, kể cả khách chưa có đơn?','Dùng LEFT JOIN từ khách hàng sang đơn hàng, nhóm theo mã khách rồi đếm COUNT(don.id).','Thêm điều kiện chỉ lấy khách có ít nhất 3 đơn.'],
'demo:w03-2'=>['KNN chọn k điểm gần nhất rồi bỏ phiếu. Naive Bayes so sánh P(C) nhân với tích P(xᵢ | C), giả định độc lập có điều kiện. Chỉ dùng tập huấn luyện để tính các tham số chuẩn hóa.','Điểm cần xét x = 4. Ba mẫu là (1,A), (3,B), (6,B). Khoảng cách lần lượt là 3, 1, 2. Với k = 3, B thắng 2 phiếu. Nếu P(A)=0,4 và P(x|A)=0,5 thì điểm Bayes của A là 0,2.','Với k = 3, ba láng giềng gần nhất có nhãn A, B, A. KNN không trọng số dự đoán lớp nào?','Lớp A được 2 trong 3 phiếu. Thử thay k và quan sát dự đoán.','Tính lại với k = 1. So sánh khi x = 1,5.'],
'demo:w03-3'=>['Mỗi lời gọi đệ quy cần giảm kích thước bài toán. Tìm kiếm nhị phân yêu cầu dãy đã sắp xếp và loại một nửa phạm vi sau mỗi bước.','Tìm 7 trong [1,3,5,7,9]. So sánh với 5 tại chỉ số 2, chuyển sang đoạn [3,4], gặp 7 tại chỉ số 3. Thời gian O(log n).','Viết hàm tính giai thừa của một số nguyên không âm.','Đặt điều kiện dừng 0! = 1, sau đó dùng n! = n × (n − 1)!.','Thử tìm 6 trong dãy trên và chỉ ra điểm dừng.'],
'demo:w03-4'=>['Stack dùng LIFO, queue dùng FIFO. BFS đánh dấu đỉnh khi đưa vào hàng đợi để tránh thăm lặp. DFS dùng ngăn xếp hoặc đệ quy.','Cho các cạnh vô hướng A–B, A–C, B–D, C–E. Từ A, xét láng giềng theo thứ tự chữ cái. BFS đi A, B, C, D, E. DFS đi A, B, D, C, E.','Vì sao duyệt BFS dùng hàng đợi?','Phần tử vào trước được lấy ra trước, nên các đỉnh được mở rộng theo từng lớp khoảng cách.','Thêm cạnh B–E rồi lập lại bảng hàng đợi.'],
'demo:w03-5'=>['Địa chỉ IPv4 dài 32 bit. Tiền tố /p để lại 32 − p bit host. Với mạng thông thường đến /30, số host dùng được là 2^(32−p) − 2.','192.168.1.75/26 có bước nhảy 64. Mạng chứa 75 bắt đầu ở 64 và kết thúc ở 127. Host hợp lệ từ 192.168.1.65 đến 192.168.1.126.','Một mạng IPv4 /26 thông thường có bao nhiêu địa chỉ host dùng được?','Có 6 bit host nên có 64 địa chỉ. Trừ địa chỉ mạng và quảng bá còn 62.','Tìm địa chỉ mạng và broadcast của 192.168.1.140/27.'],
];
W03END
cat > resources/views/print19.blade.php <<'W03END'
<!doctype html><html lang="vi"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>{{ $lesson->title }}</title><style>body{max-width:740px;margin:5% auto;padding:20px;font:17px/1.65 system-ui;color:#17314a}h1{line-height:1.25}h2,small{color:#076674}p{white-space:pre-line}section{break-inside:avoid}small{font-weight:bold}</style><small>HỌC LIỆU · W03 / PHIẾU TỰ HỌC</small><h1>{{ $lesson->title }}</h1>@foreach(['Kiến thức chính','Ví dụ có lời giải','Bài tập','Gợi ý','Tự kiểm tra'] as $i=>$title)<section><h2>{{ $i+1 }}. {{ $title }}</h2><p>{{ $note[$i] }}</p></section>@endforeach</html>
W03END
cat > resources/views/class19.blade.php <<'W03END'
<!doctype html><html lang="vi"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>{{ $lesson->title }} · Học Liệu</title><script src="/theme.js"></script><link rel="stylesheet" href="/style.css?v=room19"></head><body>
@include('hlnav')
@include('rail9')
<main class="wrap"><a href="/study#lop">← Lớp học của tôi</a><section class="panel"><h2>{{ $lesson->title }}</h2>
@if($meet)<a href="{{ $meet }}" target="_blank" rel="noopener noreferrer">Vào lớp Google Meet ↗</a>@endif
</section>
@if($errors->any())<p role="alert">{{ $errors->first() }}</p>@endif
<div class="group19"><div><section class="panel"><h3>Tài liệu học tập</h3>
@if($note)<p>{{ $note[0] }}</p><a download href="/class/{{ $lesson->id }}/notes">↓ Tải phiếu học tập (.html)</a><p><small>Mở ngoại tuyến hoặc chọn In → Lưu dưới dạng PDF.</small></p>@endif
@foreach($files as $file)<p><a download href="/class/{{ $lesson->id }}/file/{{ $file->id }}">↓ {{ $file->title }} (PDF)</a></p>@endforeach
@if(!$note && $files->isEmpty())<p>Chưa có tài liệu.</p>@endif
@if($teacher)<form class="add" method="post" enctype="multipart/form-data" action="/class/{{ $lesson->id }}/file">@csrf<label>Tên tài liệu<input name="title" maxlength="120" required></label><label>PDF tối đa 1,5 MB<input type="file" accept="application/pdf" name="pdf" required></label><button>Chia sẻ với lớp</button></form>@endif</section>
<section class="panel people19"><h3>Thành viên ({{ $members->count() }})</h3>
@if(!$assigned)<p class="muted">Chưa có giảng viên phụ trách. Quản trị viên cần phân công để bật nhắn riêng với giảng viên.</p>@endif
<a href="/class/{{ $lesson->id }}">Nhóm lớp</a>
@foreach($members as $member)
@if($member==$account->id)<span>Bạn · #{{ $member }}</span>@else<a data-peer="{{ $member }}" href="/class/{{ $lesson->id }}?peer={{ $member }}">{{ $member==$lesson->account_id?'Giảng viên':'Học viên' }} #{{ $member }} · Nhắn riêng</a>@endif
@endforeach</section></div>
<section class="panel" id="talk19" data-me="{{ $account->id }}" data-teacher="{{ $lesson->account_id }}" data-url="/class/{{ $lesson->id }}/chat?peer={{ $peer }}"><h3>{{ $peer?('Nhắn riêng · '.($peer==$lesson->account_id?'Giảng viên':'Học viên').' #'.$peer):'Thảo luận nhóm lớp' }}</h3><small>{{ $peer?'Chỉ hai người trong cuộc trò chuyện xem được tin nhắn.':'Các thành viên trong lớp có thể đọc và trả lời.' }}</small><div id="lines19" role="log" aria-live="polite"></div><form class="write" id="form19" method="post">@csrf<textarea name="body" aria-label="Tin nhắn lớp" maxlength="1500" required rows="2" placeholder="Nhập tin nhắn…"></textarea><button>Gửi</button></form><small id="status19" role="status"></small></section></div></main></div>
@include('hldock')
<script src="/room19.js"></script></body></html>
W03END
cat > resources/views/classes17.blade.php <<'W03END'
@php
$tasks=['demo:w03-0'=>['Vì sao quan hệ cùng số dư khi chia cho 3 là quan hệ tương đương?','Hai số có cùng số dư khi hiệu của chúng chia hết cho 3. Xét lần lượt hiệu a − a, b − a và tổng (a − b) + (b − c).'],
'demo:w03-1'=>['Làm sao đếm số đơn của từng khách, kể cả khách chưa có đơn?','Dùng LEFT JOIN từ khách hàng sang đơn hàng, nhóm theo mã khách rồi đếm COUNT(don.id).'],
'demo:w03-2'=>['Với k = 3, ba láng giềng gần nhất có nhãn A, B, A. KNN không trọng số dự đoán lớp nào?','Lớp A được 2 trong 3 phiếu. Thử thay k và quan sát dự đoán.'],
'demo:w03-3'=>['Viết hàm tính giai thừa của một số nguyên không âm.','Đặt điều kiện dừng 0! = 1, sau đó dùng n! = n × (n − 1)!.'],
'demo:w03-4'=>['Vì sao duyệt BFS dùng hàng đợi?','Phần tử vào trước được lấy ra trước, nên các đỉnh được mở rộng theo từng lớp khoảng cách.'],
'demo:w03-5'=>['Một mạng IPv4 /26 thông thường có bao nhiêu địa chỉ host dùng được?','Có 6 bit host nên có 64 địa chỉ. Trừ địa chỉ mạng và quảng bá còn 62.']];
$counts=DB::table('lesson_bookings')->whereIn('lesson_id',$lessons->pluck('id'))->selectRaw('lesson_id,count(*) as booked')->groupBy('lesson_id')->pluck('booked','lesson_id');
@endphp
<p class="muted">Giờ Việt Nam · Đăng ký để vào Google Meet, tải tài liệu và nhắn tin trong lớp.</p>
<div class="classes17">
@forelse($lessons as $lesson)
@php
$start=\Carbon\CarbonImmutable::parse($lesson->starts_at,'UTC')->setTimezone('Asia/Ho_Chi_Minh');
$left=max(0,$lesson->capacity-($counts[$lesson->id]??0));
$task=$tasks[$lesson->meeting_url]??null;
$code=explode(',',(string)config('study.rooms'))[(int)substr($lesson->meeting_url,9)]??'';
$meet=$task?(preg_match('/^[a-z]{3}-[a-z]{4}-[a-z]{3}$/D',$code)?'https://meet.google.com/'.$code:null):$lesson->meeting_url;
$joined=in_array($lesson->id,$bookings);
@endphp
<article class="class17"><div class="when17"><b>{{ $start->format('d/m') }}</b><strong>{{ $start->format('H:i') }}</strong><small>{{ $meet?'Google Meet':'Tự luyện' }}</small></div>
<h3>{{ $lesson->title }}</h3><p>Còn {{ $left }}/{{ $lesson->capacity }} chỗ</p>
@if($joined || $account?->id===$lesson->account_id)
<a class="room19" href="/class/{{ $lesson->id }}">Tài liệu & trao đổi trong lớp →</a>
@if($meet)<a class="join18" href="{{ $meet }}" target="_blank" rel="noopener noreferrer">Vào lớp Google Meet ↗</a>@endif
@if($task)<strong>✓ Đã đăng ký</strong><details><summary>Bài tập tự luyện</summary><p>{{ $task[0] }}</p><details><summary>Xem gợi ý</summary><p>{{ $task[1] }}</p></details></details>
@endif
@elseif($account?->role==='admin' && $task)
<form class="add" method="post" action="/study/{{ $lesson->id }}/assign">@csrf<label>Phân công giảng viên<select name="teacher" required><option value="">Chọn giảng viên</option>@foreach(DB::table('accounts')->where('active',true)->where('role','teacher')->get(['id','email']) as $t)<option value="{{ $t->id }}" @selected($t->id==$lesson->account_id)>{{ $t->email }}</option>@endforeach</select></label><button>Phân công</button></form>
@elseif($start->isPast())<strong>Đang diễn ra · Đã đóng đăng ký</strong>
@elseif(!$left)<strong>Đã đủ chỗ</strong>
@elseif($account?->role==='buyer')<form method="post" action="/study/lessons/{{ $lesson->id }}/book">@csrf<button>Đăng ký miễn phí</button></form>
@elseif(!$account)<a href="/account">Đăng nhập để đăng ký →</a>
@endif
</article>
@empty<p>Chưa có buổi học sắp tới.</p>@endforelse
</div>
W03END
cat > public/room19.js <<'W03END'
(()=>{const t=document.querySelector('#talk19'),f=document.querySelector('#form19'),log=document.querySelector('#lines19'),status=document.querySelector('#status19'),q=f.querySelector('textarea'),b=f.querySelector('button'),url=t.dataset.url;let latest=-1,seq=0;
async function load(){const n=++seq;try{const r=await fetch(url,{headers:{Accept:'application/json'},cache:'no-store'});if(!r.ok)throw Error();const data=await r.json();if(n!==seq)return;data.contacts.forEach(i=>document.querySelector('[data-peer="'+i+'"]')?.classList.add('contact19'));const id=data.lines.at(-1)?.id||0;if(id===latest)return;const go=latest<0||log.scrollTop+log.clientHeight>=log.scrollHeight-60;latest=id;log.replaceChildren();if(!id)log.textContent='Chưa có tin nhắn. Hãy bắt đầu cuộc trò chuyện.';for(const m of data.lines){const div=document.createElement('div'),s=document.createElement('small');div.className=m.sender==t.dataset.me?'me13':'ai13';s.textContent=(m.sender==t.dataset.me?'Bạn':m.sender==t.dataset.teacher?'Giảng viên':'Học viên #'+m.sender)+' · '+new Date(m.created_at.replace(' ','T')+'Z').toLocaleString('vi-VN',{timeZone:'Asia/Ho_Chi_Minh'});div.append(s,document.createElement('br'),document.createTextNode(m.body));log.append(div)}if(go)log.scrollTop=log.scrollHeight;}catch{status.textContent='Chưa tải được tin nhắn. Kiểm tra kết nối hoặc đăng nhập lại.'}}
f.onsubmit=async e=>{e.preventDefault();if(!q.value.trim()||b.disabled)return;b.disabled=true;const value=q.value;try{const r=await fetch(url,{method:'POST',body:new FormData(f),headers:{Accept:'application/json'}});if(!r.ok||!(await r.json()).ok)throw Error();if(value===q.value)q.value='';status.textContent='Đã gửi';await load();log.scrollTop=log.scrollHeight}catch{status.textContent='Không gửi được. Nội dung vẫn được giữ để thử lại.'}finally{b.disabled=false}};load();setInterval(()=>{if(!document.hidden)load()},5000)})();
W03END
cat > routes/rooms19.php <<'W03END'
<?php
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Route;
function room19(Request $r,int $id){
 $account=account($r);abort_unless($account,403);
 $lesson=DB::table('lessons')->find($id);abort_unless($lesson,404);
 $teacher=$lesson->account_id==$account->id&&$account->role==='teacher';
 $members=DB::table('lesson_bookings')->where('lesson_id',$id)->pluck('account_id');
 abort_unless($teacher||$members->contains($account->id),403);
 $assigned=DB::table('accounts')->where('id',$lesson->account_id)->where('role','teacher')->where('active',true)->exists();
 if($assigned)$members->prepend($lesson->account_id);
 $peer=$r->integer('peer');abort_if($peer&&(!$members->contains($peer)||$peer==$account->id),403);
 return compact('account','lesson','teacher','members','assigned','peer');
}
Route::post('/study/{id}/assign',function(Request $r,int $id){
 requireRole($r,'admin');$t=DB::table('accounts')->where('active',true)->where('role','teacher')->find($r->integer('teacher'));abort_unless($t,422);
 DB::table('lessons')->where('id',$id)->where('meeting_url','like','demo:w03-%')->update(['account_id'=>$t->id]);return redirect('/study#lop');
});
Route::get('/class/{id}',function(Request $r,int $id){
 $data=room19($r,$id);$lesson=$data['lesson'];$key=$lesson->meeting_url;
 $notes=require base_path('resources/notes19.php');$note=$notes[$key]??null;
 $meet=$key;if(str_starts_with($key,'demo:')){$code=explode(',',(string)config('study.rooms'))[(int)substr($key,9)]??'';$meet=preg_match('/^[a-z]{3}-[a-z]{4}-[a-z]{3}$/D',$code)?'https://meet.google.com/'.$code:null;}
 $files=DB::table('class_files')->where('lesson_id',$id)->latest('id')->get(['id','title']);
 return response()->view('class19',$data+compact('note','files','meet'))->header('Cache-Control','private, no-store');
});
Route::get('/class/{id}/notes',function(Request $r,int $id){
 $lesson=room19($r,$id)['lesson'];$note=(require base_path('resources/notes19.php'))[$lesson->meeting_url]??null;abort_unless($note,404);
 return response()->view('print19',compact('lesson','note'))->header('Content-Disposition','attachment; filename="HocLieu-'.$id.'.html"')->header('Cache-Control','private, no-store');
});
Route::post('/class/{id}/file',function(Request $r,int $id){
 abort_unless(room19($r,$id)['teacher'],403);$d=$r->validate(['title'=>'required|string|max:120','pdf'=>'required|file|mimes:pdf|max:1536']);
 DB::table('class_files')->insert(['lesson_id'=>$id,'title'=>$d['title'],'payload'=>base64_encode(file_get_contents($r->file('pdf')->getRealPath())),'created_at'=>now(),'updated_at'=>now()]);return back();
})->middleware('throttle:5,1');
Route::get('/class/{id}/file/{file}',function(Request $r,int $id,int $file){room19($r,$id);$f=DB::table('class_files')->where('lesson_id',$id)->find($file);abort_unless($f,404);return response(base64_decode($f->payload),200,['Content-Type'=>'application/pdf','X-Content-Type-Options'=>'nosniff','Cache-Control'=>'private, no-store','Content-Disposition'=>'attachment; filename="TaiLieu-'.$id.'-'.$file.'.pdf"']);});
Route::get('/class/{id}/chat',function(Request $r,int $id){
 $data=room19($r,$id);$me=$data['account']->id;$peer=$data['peer'];$q=DB::table('class_lines')->where('lesson_id',$id);
 if(!$peer)$q->whereNull('recipient');else $q->where(fn($x)=>$x->where(fn($y)=>$y->where('sender',$me)->where('recipient',$peer))->orWhere(fn($y)=>$y->where('sender',$peer)->where('recipient',$me)));
 $lines=$q->latest('id')->limit(100)->get(['id','body','sender','created_at'])->reverse()->values();
 $contacts=DB::table('class_lines')->where('lesson_id',$id)->where('recipient',$me)->distinct()->pluck('sender');
 return response()->json(compact('lines','contacts'))->header('Cache-Control','private, no-store');
});
Route::post('/class/{id}/chat',function(Request $r,int $id){$data=room19($r,$id);$d=$r->validate(['body'=>'required|string|max:1500']);DB::table('class_lines')->insert(['lesson_id'=>$id,'sender'=>$data['account']->id,'recipient'=>$data['peer']?:null,'body'=>$d['body'],'created_at'=>now(),'updated_at'=>now()]);return response()->json(['ok'=>true]);})->middleware('throttle:30,1');
W03END
cat >> public/style.css <<'W03END'

.group19{display:grid;grid-template-columns:minmax(0,2fr) minmax(0,3fr);gap:16px;align-items:start}.group19 h3{margin-top:0}.group19 .panel{margin:0 0 16px}.people19{display:grid;gap:12px}.people19 .contact19:after{content:' · Đã nhắn';color:var(--accent)}#lines19{display:flex;flex-direction:column;gap:10px;overflow:auto;height:clamp(240px,46vh,510px);padding:15px 4px;border-block:1px solid var(--line);margin:14px 0;overflow-wrap:anywhere}#lines19>div{max-width:88%;white-space:pre-wrap;padding:10px 14px}#lines19 small{display:inline;color:inherit}#form19 textarea{min-width:0}.class17 .room19{padding:10px;text-align:center;border:1px solid var(--line);border-radius:12px}.class17 details{margin-top:6px}@media(max-width:800px){.group19{grid-template-columns:minmax(0,1fr)}}
W03END
printf '\n%s\n' "require __DIR__.'/rooms19.php';" >> routes/web.php
sed -i 's/style.css?v=meet18/style.css?v=room19/g' resources/views/study.blade.php
sed -i '/^    $bookings = /a\    if($account){$lessons=DB::table("lessons")->where("starts_at",">",now()->subHour())->orWhereIn("id",$bookings)->orWhere("account_id",$account->id)->orderBy("starts_at")->get();}' routes/study.php
php -l routes/rooms19.php
php -l routes/web.php
php -l routes/study.php
php -l resources/notes19.php
php -l database/migrations/2026_12_13_000007_classrooms.php
CLASS19

RUN <<'ROOM20'
set -e
cat > resources/views/class19.blade.php <<'W03END'
<!doctype html><html lang="vi"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>{{ $lesson->title }} · Học Liệu</title><script src="/theme.js"></script><link rel="stylesheet" href="/style.css?v=room19"><link rel="stylesheet" href="/room20.css"></head><body>
@include('hlnav')
@include('rail9')
<main class="wrap room20"><div class="bar20"><a href="/study#lop">← Lớp học của tôi</a>@include('hldock')
</div>
@php($parts20 = explode(' · ', $lesson->title, 2))
<section class="hero20"><div><strong>{{ count($parts20)>1?$parts20[0]:'Lớp trực tuyến' }}</strong><h2>{{ $parts20[1] ?? $parts20[0] }}</h2></div>
@if($meet)<a href="{{ $meet }}" target="_blank" rel="noopener noreferrer"><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><rect x="2" y="5" width="13" height="14" rx="3"/><path d="M15 10l7-4v12l-7-4Z"/></svg> Vào Google Meet ↗</a>@endif
</section>
@if($errors->any())<p role="alert">{{ $errors->first() }}</p>@endif
<div class="group19"><div><section class="panel"><h3><i><svg aria-hidden="true" width="21" height="21" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M12 6Q7 2 2 5v14q5-3 10 1 5-4 10-1V5q-5-3-10 1v14"/></svg></i>Tài liệu học tập</h3>
@if($note)<p>{{ $note[0] }}</p><a download href="/class/{{ $lesson->id }}/notes">↓ Tải phiếu học tập (.html)</a><p><small>Mở ngoại tuyến hoặc chọn In → Lưu dưới dạng PDF.</small></p>@endif
@foreach($files as $file)<p><a download href="/class/{{ $lesson->id }}/file/{{ $file->id }}">↓ {{ $file->title }} (PDF)</a></p>@endforeach
@if(!$note && $files->isEmpty())<p>Chưa có tài liệu.</p>@endif
@if($teacher)<form class="add" method="post" enctype="multipart/form-data" action="/class/{{ $lesson->id }}/file">@csrf<label>Tên tài liệu<input name="title" maxlength="120" required></label><label>PDF tối đa 1,5 MB<input type="file" accept="application/pdf" name="pdf" required></label><button>Chia sẻ với lớp</button></form>@endif</section>
<section class="panel people19"><h3><i><svg aria-hidden="true" width="21" height="21" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M16 7a4 4 0 1 1-8 0 4 4 0 1 1 8 0M4 21a8 7 0 0 1 16 0"/></svg></i>Thành viên ({{ $members->count() }})</h3>
@if(!$assigned)<p class="muted">Chưa có giảng viên phụ trách. </p>@endif
<a class="{{ !$peer?'on20':'' }}" href="/class/{{ $lesson->id }}#talk19"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M21 11a9 9 0 0 1-9 9 10 10 0 0 1-4-.9L3 21l1.5-5A9 9 0 1 1 21 11ZM7 10h10M7 14h6"/></svg> Nhóm lớp</a>
@foreach($members as $member)
@if($member==$account->id)<span><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M16 7a4 4 0 1 1-8 0 4 4 0 1 1 8 0M4 21a8 7 0 0 1 16 0"/></svg> Bạn · #{{ $member }}</span>@else<a class="{{ $peer==$member?'on20':'' }}" data-peer="{{ $member }}" href="/class/{{ $lesson->id }}?peer={{ $member }}#talk19"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M16 7a4 4 0 1 1-8 0 4 4 0 1 1 8 0M4 21a8 7 0 0 1 16 0"/></svg>{{ $member==$lesson->account_id?'Giảng viên':'Học viên' }} #{{ $member }} · Nhắn riêng</a>@endif
@endforeach</section></div>
<section class="panel" id="talk19" data-me="{{ $account->id }}" data-teacher="{{ $lesson->account_id }}" data-url="/class/{{ $lesson->id }}/chat?peer={{ $peer }}"><h3><i><svg aria-hidden="true" width="21" height="21" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M21 11a9 9 0 0 1-9 9 10 10 0 0 1-4-.9L3 21l1.5-5A9 9 0 1 1 21 11ZM7 10h10M7 14h6"/></svg></i>{{ $peer?('Nhắn riêng · '.($peer==$lesson->account_id?'Giảng viên':'Học viên').' #'.$peer):'Thảo luận nhóm lớp' }}</h3><small>{{ $peer?'Chỉ hai người trong cuộc trò chuyện xem được tin nhắn.':'Các thành viên trong lớp có thể đọc và trả lời.' }}</small><div id="lines19" role="log" aria-live="polite"></div><form class="write" id="form19" method="post">@csrf<textarea name="body" aria-label="Tin nhắn lớp" maxlength="1500" required rows="1" placeholder="Nhập tin nhắn…"></textarea><button>Gửi</button></form><small id="status19" role="status"></small></section></div></main></div>

<script src="/room19.js?v=20"></script></body></html>
W03END
cat > public/room20.css <<'W03END'
.room20{--wash:color-mix(in srgb,var(--accent) 8%,transparent);overflow-wrap:anywhere}.room20 a{text-decoration:none}.bar20,.hero20,.room20 h3,.hero20 a,.people19>a,.people19>span,.room20 a[download]{display:flex;align-items:center;gap:10px}.bar20,.hero20{justify-content:space-between;flex-wrap:wrap;margin-bottom:16px}.bar20>a{font-weight:650;color:var(--accent)}.bar20 #hlDock{position:static;width:auto}.bar20 #hlDock .hlRail{display:flex;flex-direction:row;gap:8px}.bar20 .hlRail button{width:42px;height:42px}.bar20 #hlPanel{position:fixed;right:14px;bottom:14px;z-index:9999;max-width:calc(100vw - 28px)}
.hero20{background:radial-gradient(circle at 77% 155%,transparent 19%,#aaffff44 19.2%,transparent 19.5%,transparent 24%,#aaffff33 24.2%,transparent 24.5%,transparent 30%,#aaffff22 30.2%,transparent 30.6%),linear-gradient(115deg,#102949,#075677 60%,#02877f);padding:clamp(20px,3vw,36px);border-radius:22px;gap:20px;color:white}.hero20>div{flex:1 1 340px}.hero20 strong{font-size:13px;color:#98f8eb;letter-spacing:.12em;text-transform:uppercase}.hero20 h2{font-size:clamp(22px,2vw,32px);line-height:1.25;margin:7px 0 0;color:white}.hero20 a{background:#fff;color:#064e58;padding:13px 18px;border-radius:14px;font-weight:750;box-shadow:0 6px 20px #06213933}
.room20 .panel{padding:20px;box-shadow:0 7px 23px #07306009;border-radius:19px;min-width:0}.room20 h3{font-size:18px;line-height:1.3;margin:0 0 12px}.room20 h3 i,.empty20 svg{display:grid;place-items:center;color:var(--accent);background:var(--wash);border-radius:12px;padding:9px}.people19 h3 i{background:#efeaff;color:#6849ba}.room20 p,.room20 .people19{font-size:15px;line-height:1.6}.room20 a[download]{background:var(--wash);color:var(--accent);font-weight:700;font-size:15px;border-radius:12px;padding:12px 14px}.room20 small{font-size:13px;line-height:1.5}.room20 p:last-child{margin:10px 0 0}.room20 .people19{gap:5px;max-height:350px;overflow:auto}.people19 .muted{margin:0 0 6px;font-size:14px}.people19>a,.people19>span{padding:9px 12px;border-radius:11px}.people19 a:hover,.people19 .on20{background:var(--wash);color:var(--accent);font-weight:700}.room20 a:hover{text-decoration:underline}.room20 svg{flex:none}
.room20 .group19{align-items:stretch}.room20 #talk19{display:flex;flex-direction:column;scroll-margin-top:130px}.room20 #talk19 h3{margin-bottom:5px}.room20 #lines19{flex:1 1 280px;min-height:230px;background:linear-gradient(var(--wash),transparent);border:0;border-radius:14px;padding:14px}.empty20{display:grid;justify-items:center;text-align:center;margin:auto;gap:6px;font-size:14px;color:var(--muted)}.empty20 b{font-size:18px;color:var(--ink)}.empty20 svg{box-sizing:content-box;padding:16px;border-radius:50%;margin-bottom:9px}.room20 #form19{display:grid;grid-template-columns:minmax(0,1fr) auto;gap:10px;align-items:end;margin:0}.room20 #form19 textarea{width:100%;min-height:48px;resize:vertical;padding:12px 15px;border-radius:16px;font-size:16px}.room20 #form19 button{border-radius:16px;min-height:48px;padding:10px 20px}@media(max-width:900px){.room20 .group19{grid-template-columns:minmax(0,1fr)}.room20 .panel{padding:15px}.hero20 a{justify-content:center;width:100%}.room20 #lines19{flex:none;height:320px}}
W03END
cat > public/room19.js <<'W03END'
(()=>{const t=document.querySelector('#talk19'),f=document.querySelector('#form19'),log=document.querySelector('#lines19'),status=document.querySelector('#status19'),q=f.querySelector('textarea'),b=f.querySelector('button'),url=t.dataset.url;let latest=-1,seq=0;
async function load(){const n=++seq;try{const r=await fetch(url,{headers:{Accept:'application/json'},cache:'no-store'});if(!r.ok)throw Error();const data=await r.json();if(n!==seq)return;data.contacts.forEach(i=>document.querySelector('[data-peer="'+i+'"]')?.classList.add('contact19'));const id=data.lines.at(-1)?.id||0;if(id===latest)return;const go=latest<0||log.scrollTop+log.clientHeight>=log.scrollHeight-60;latest=id;log.replaceChildren();if(!id)log.innerHTML='<section class="empty20"><svg aria-hidden="true" width="38" height="38" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M21 11a9 9 0 0 1-9 9 10 10 0 0 1-4-.9L3 21l1.5-5A9 9 0 1 1 21 11ZM7 10h10M7 14h6"/></svg><b>Bắt đầu trò chuyện</b><span>Gửi lời chào hoặc đặt câu hỏi về bài học.</span></section>';for(const m of data.lines){const div=document.createElement('div'),s=document.createElement('small');div.className=m.sender==t.dataset.me?'me13':'ai13';s.textContent=(m.sender==t.dataset.me?'Bạn':m.sender==t.dataset.teacher?'Giảng viên':'Học viên #'+m.sender)+' · '+new Date(m.created_at.replace(' ','T')+'Z').toLocaleString('vi-VN',{timeZone:'Asia/Ho_Chi_Minh'});div.append(s,document.createElement('br'),document.createTextNode(m.body));log.append(div)}if(go)log.scrollTop=log.scrollHeight;}catch{status.textContent='Chưa tải được tin nhắn. Kiểm tra kết nối hoặc đăng nhập lại.'}}
f.onsubmit=async e=>{e.preventDefault();if(!q.value.trim()||b.disabled)return;b.disabled=true;const value=q.value;try{const r=await fetch(url,{method:'POST',body:new FormData(f),headers:{Accept:'application/json'}});if(!r.ok||!(await r.json()).ok)throw Error();if(value===q.value)q.value='';status.textContent='Đã gửi';await load();log.scrollTop=log.scrollHeight}catch{status.textContent='Không gửi được. Nội dung vẫn được giữ để thử lại.'}finally{b.disabled=false}};load();setInterval(()=>{if(!document.hidden)load()},5000)})();
W03END
ROOM20

RUN <<'SHOP21'
cat > resources/views/quick6.blade.php <<'W03END'
<nav class="shortcuts" aria-label="Khám phá nhanh"><button type="button" class="shop21" aria-expanded="false" aria-controls="kinds21"><span style="color:#096076;background:#ddf6f9"><svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M4 11v10h16V11M5 3h14l3 6q-2 5-5 1-2 4-5 0-3 4-5 0-3 4-5-1zM10 21v-6h4v6"/></svg></span>Cửa hàng <i aria-hidden="true">⌄</i></button><a href="/study#lop"><span style="color:#127c59;background:#dff8eb"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M2 8l10-5 10 5-10 5zM6 10v6q6 6 12 0v-6M22 8v9"/></svg></span>Lớp online</a><a href="/discussion"><span style="color:#355fc1;background:#e3edff"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M21 11a9 9 0 0 1-9 9 10 10 0 0 1-4-.9L3 21l1.5-5A9 9 0 1 1 21 11ZM7 10h10M7 14h6"/></svg></span>Thảo luận</a><a href="/exchange"><span style="color:#b33464;background:#ffe4ef"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M3 7h17l-5-5M21 17H4l5 5"/></svg></span>Trao đổi tài liệu và đồ dùng</a><div id="kinds21" hidden><a href="/?kind=Giáo%20trình#hoclieu"><span style="color:#007e95;background:#dbf6fa"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M12 6Q7 2 2 5v14q5-3 10 1 5-4 10-1V5q-5-3-10 1v14"/></svg></span>Giáo trình</a><a href="/?kind=Tham%20khảo#hoclieu"><span style="color:#7751c3;background:#eee7ff"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M2 7l10-5 10 5-10 5zM2 12l10 5 10-5M2 17l10 5 10-5"/></svg></span>Tham khảo</a><a href="/?kind=Học%20cụ#hoclieu"><span style="color:#bc5123;background:#ffebdb"><svg aria-hidden="true" width="26" height="26" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M4 16L16 4q2-2 4 0t0 4L8 20l-5 1zM14 6l4 4M5 15l4 4"/></svg></span>Học cụ</a></div></nav><style>.shop21.shop21{display:flex;background:transparent;color:var(--ink);border:0;box-shadow:none;padding:8px 9px;gap:10px;align-items:center;font-size:15px;font-weight:650;cursor:pointer;border-radius:12px;justify-content:flex-start;width:100%}.shop21 i{font-style:normal;margin-left:auto;line-height:1;transition:transform .2s}.shop21[aria-expanded=true] i{transform:rotate(180deg)}.shop21:hover,.shop21[aria-expanded=true],#kinds21 a:hover,#kinds21 a[aria-current]{background:color-mix(in srgb,var(--accent) 9%,transparent);color:var(--accent)}.rail9 .shop21 span{display:grid;place-items:center;width:36px;height:36px;border-radius:12px}.rail9 #kinds21{margin:4px 0 6px 26px;border-left:2px solid var(--line);padding-left:8px}.rail9 #kinds21 a span{flex-basis:29px;height:29px;border-radius:9px}.rail9 #kinds21 svg{width:17px}.rail9 #kinds21 a{font-size:14px;gap:8px}.wrap nav.shortcuts{grid-template-columns:repeat(4,minmax(0,1fr));align-items:start}.shortcuts .shop21{display:grid;justify-items:center;justify-content:center;padding:0 4px 6px;gap:8px;line-height:inherit}.shortcuts .shop21 span{grid-column:1/3}.shortcuts #kinds21:not([hidden]){display:grid;grid-column:1/-1;grid-template-columns:repeat(3,minmax(0,1fr));border-top:1px solid var(--line);padding-top:12px}.shortcuts #kinds21 a{padding:8px 2px;border-radius:14px;font-size:14px}.shortcuts #kinds21 span{height:38px;width:38px;border-radius:12px}.shortcuts #kinds21 svg{width:20px}@media(max-width:600px){.wrap nav.shortcuts{grid-template-columns:repeat(2,minmax(0,1fr))}.shortcuts #kinds21 a{font-size:13px}}</style>
<script>(()=>{const b=document.querySelector('.shop21'),panel=document.getElementById('kinds21');function show(v){panel.hidden=!v;b.setAttribute('aria-expanded',String(v))}b.onclick=()=>show(panel.hidden);const kind=new URLSearchParams(location.search).get('kind');for(const a of panel.querySelectorAll('a'))if(a.textContent.trim()===kind){a.setAttribute('aria-current','page');show(true)}})()</script>
W03END
cat > resources/views/rail9.blade.php <<'W03END'
@if(!request()->is('/'))
<div class="layout9"><aside class="rail9"><details id="menu9" open><summary><svg aria-hidden="true" width="21" height="21" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M2 7l10-5 10 5-10 5zM2 12l10 5 10-5M2 17l10 5 10-5"/></svg> Danh mục <span aria-hidden="true">⌄</span></summary>
<nav aria-label="Danh mục học liệu"><div><div style="display:flex;align-items:center"><a style="flex:1" href="/#hoclieu"><span style="color:#096076;background:#ddf6f9"><svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M4 11v10h16V11M5 3h14l3 6q-2 5-5 1-2 4-5 0-3 4-5 0-3 4-5-1zM10 21v-6h4v6"/></svg></span>Cửa hàng</a><button type="button" class="shop21" style="width:40px" aria-label="Danh mục cửa hàng" aria-expanded="false" aria-controls="kinds21"><i aria-hidden="true">⌄</i></button></div><div id="kinds21" hidden><a href="/?kind=Giáo%20trình#hoclieu"><span style="color:#007e95;background:#dbf6fa"><svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M12 6Q7 2 2 5v14q5-3 10 1 5-4 10-1V5q-5-3-10 1v14"/></svg></span>Giáo trình</a><a href="/?kind=Tham%20khảo#hoclieu"><span style="color:#7751c3;background:#eee7ff"><svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M2 7l10-5 10 5-10 5zM2 12l10 5 10-5M2 17l10 5 10-5"/></svg></span>Tham khảo</a><a href="/?kind=Học%20cụ#hoclieu"><span style="color:#bc5123;background:#ffebdb"><svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M4 16L16 4q2-2 4 0t0 4L8 20l-5 1zM14 6l4 4M5 15l4 4"/></svg></span>Học cụ</a></div></div><a href="/study#lop"><span style="color:#127c59;background:#dff8eb"><svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M2 8l10-5 10 5-10 5zM6 10v6q6 6 12 0v-6M22 8v9"/></svg></span>Lớp online</a><a href="/discussion"><span style="color:#355fc1;background:#e3edff"><svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M21 11a9 9 0 0 1-9 9 10 10 0 0 1-4-.9L3 21l1.5-5A9 9 0 1 1 21 11ZM7 10h10M7 14h6"/></svg></span>Thảo luận</a><a href="/exchange"><span style="color:#b33464;background:#ffe4ef"><svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M3 7h17l-5-5M21 17H4l5 5"/></svg></span>Trao đổi tài liệu và đồ dùng</a></nav><div class="sep9">Lối tắt của bạn</div><nav aria-label="Lối tắt của bạn">
<a href="/study"><span><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M2 8l10-5 10 5-10 5zM6 10v6q6 6 12 0v-6M22 8v9"/></svg></span>Góc học tập</a><a href="/assistant"><span><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M21 11a9 9 0 0 1-9 9 10 10 0 0 1-4-.9L3 21l1.5-5A9 9 0 1 1 21 11ZM7 10h10M7 14h6"/></svg></span>Trợ lý</a><a href="/cart"><span><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M2 3h3l3 13h11l3-10H6M10 20a1 1 0 1 1-2 0 1 1 0 0 1 2 0M20 20a1 1 0 1 1-2 0 1 1 0 0 1 2 0"/></svg></span>Giỏ hàng</a><a href="/notifications"><span><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M5 10a7 7 0 0 1 14 0v4l2 3H3l2-3zM10 20q2 3 4 0"/></svg></span>Thông báo</a><a href="/notifications?saved=1"><span><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M12 21L3 12C-2 4 7 0 12 6c5-6 14-2 9 6z"/></svg></span>Yêu thích</a><a href="/account"><span><svg aria-hidden="true" width="20" height="20" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M16 7a4 4 0 1 1-8 0 4 4 0 1 1 8 0M4 21a8 7 0 0 1 16 0"/></svg></span>Tài khoản</a>
</nav></details></aside><style>.shop21.shop21{display:flex;background:transparent;color:var(--ink);border:0;box-shadow:none;padding:8px 9px;gap:10px;align-items:center;font-size:15px;font-weight:650;cursor:pointer;border-radius:12px;justify-content:flex-start;width:100%}.shop21 i{font-style:normal;margin-left:auto;line-height:1;transition:transform .2s}.shop21[aria-expanded=true] i{transform:rotate(180deg)}.shop21:hover,.shop21[aria-expanded=true],#kinds21 a:hover,#kinds21 a[aria-current]{background:color-mix(in srgb,var(--accent) 9%,transparent);color:var(--accent)}.rail9 .shop21 span{display:grid;place-items:center;width:36px;height:36px;border-radius:12px}.rail9 #kinds21{margin:4px 0 6px 26px;border-left:2px solid var(--line);padding-left:8px}.rail9 #kinds21 a span{flex-basis:29px;height:29px;border-radius:9px}.rail9 #kinds21 svg{width:17px}.rail9 #kinds21 a{font-size:14px;gap:8px}.wrap nav.shortcuts{grid-template-columns:repeat(4,minmax(0,1fr));align-items:start}.shortcuts .shop21{display:grid;justify-items:center;justify-content:center;padding:0 4px 6px;gap:8px;line-height:inherit}.shortcuts .shop21 span{grid-column:1/3}.shortcuts #kinds21:not([hidden]){display:grid;grid-column:1/-1;grid-template-columns:repeat(3,minmax(0,1fr));border-top:1px solid var(--line);padding-top:12px}.shortcuts #kinds21 a{padding:8px 2px;border-radius:14px;font-size:14px}.shortcuts #kinds21 span{height:38px;width:38px;border-radius:12px}.shortcuts #kinds21 svg{width:20px}@media(max-width:600px){.wrap nav.shortcuts{grid-template-columns:repeat(2,minmax(0,1fr))}.shortcuts #kinds21 a{font-size:13px}}</style>
<script>(()=>{const b=document.querySelector('.shop21'),panel=document.getElementById('kinds21');function show(v){panel.hidden=!v;b.setAttribute('aria-expanded',String(v))}b.onclick=()=>show(panel.hidden);const kind=new URLSearchParams(location.search).get('kind');for(const a of panel.querySelectorAll('a'))if(a.textContent.trim()===kind){a.setAttribute('aria-current','page');show(true)}})()</script>
<script>(()=>{const m=document.getElementById('menu9'),small=matchMedia('(max-width: 1050px)');function size(){m.open=!small.matches}size();small.addEventListener('change',size);const links=[...m.querySelectorAll('a')];const here=links.find(a=>a.pathname===location.pathname&&a.search===location.search&&a.hash===location.hash)||links.find(a=>a.pathname===location.pathname&&!a.search&&!a.hash);if(here){here.setAttribute('aria-current','page');if(m.open&&here.offsetTop>m.clientHeight-55)m.scrollTop=here.offsetTop-m.clientHeight+65}})()</script>
@endif
W03END
SHOP21

RUN <<'LINKS22'
set -e
sed -i '/<a class="room19"/c\<div class="actions22"><a href="/class/{{ $lesson->id }}#notes22"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M12 6Q7 2 2 5v14q5-3 10 1 5-4 10-1V5q-5-3-10 1v14"/></svg>Tài liệu</a><a href="/class/{{ $lesson->id }}#talk19"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M21 11a9 9 0 0 1-9 9 10 10 0 0 1-4-.9L3 21l1.5-5A9 9 0 1 1 21 11ZM7 10h10M7 14h6"/></svg>Trao đổi</a></div>' resources/views/classes17.blade.php
sed -i 's/<div class="group19"><div><section class="panel">/<div class="group19"><div><section class="panel" id="notes22">/' resources/views/class19.blade.php
sed -i 's/style.css?v=room19/style.css?v=links22/g' resources/views/study.blade.php resources/views/class19.blade.php
cat >> public/style.css <<'W03END'

.class17 .actions22{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,105px),1fr));gap:8px}.actions22 a{display:flex;align-items:center;justify-content:center;gap:6px;min-height:45px;padding:6px 3px;box-sizing:border-box;border-radius:12px;background:var(--surface);border:1px solid var(--line);color:var(--accent);font-size:14px;font-weight:700;text-decoration:none;white-space:nowrap}.actions22 a:last-child{color:var(--ink);background:color-mix(in srgb,#9282ff 12%,var(--surface));border-color:color-mix(in srgb,#9282ff 35%,var(--line))}.actions22 a:last-child svg{color:color-mix(in srgb,#9583ff 65%,var(--ink))}.actions22 a:is(:focus-visible,:hover){border-color:currentColor;box-shadow:0 3px 10px #18255818}#notes22{scroll-margin-top:130px}
W03END
grep -q actions22 resources/views/classes17.blade.php
grep -q notes22 resources/views/class19.blade.php
LINKS22

RUN <<'ROOMLINK23'
set -e
sed -i '/<div class="actions22">/c\<a class="room23" href="/class/{{ $lesson->id }}"><svg aria-hidden="true" width="19" height="19" viewBox="0 0 24 24" stroke="currentColor" fill="none" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"><path d="M12 6Q7 2 2 5v14q5-3 10 1 5-4 10-1V5q-5-3-10 1v14"/></svg><span>Tài liệu &amp; trao đổi</span></a>' resources/views/classes17.blade.php
sed -i 's/style.css?v=links22/style.css?v=room23/g' resources/views/study.blade.php
cat >> public/style.css <<'STYLE23'
.class17>a.room23{display:flex;align-items:center;justify-content:center;gap:8px;min-height:46px;box-sizing:border-box;padding:10px 6px;border:1px solid var(--line);border-radius:13px;background:color-mix(in srgb,var(--accent) 10%,var(--surface));font-size:15px;font-weight:700;line-height:1.4;text-align:center;text-decoration:none;color:var(--accent)}.room23 svg{flex:none}.class17>a.room23:is(:hover,:focus-visible){text-decoration:none;border-color:var(--accent);background:color-mix(in srgb,var(--accent) 16%,var(--surface))}
STYLE23
grep -q room23 resources/views/classes17.blade.php
ROOMLINK23

RUN <<'SOCIAL25'
set -e
mkdir -p app/Http/Middleware
cat > database/migrations/2026_12_14_000008_social25.php <<'END25'
<?php
use Illuminate\Support\Facades\Schema;
return new class extends Illuminate\Database\Migrations\Migration {
 function up():void{
 Schema::create('cards25',function($t){$t->unsignedBigInteger('id')->primary();$t->string('nickname',50)->nullable();$t->string('bio',240)->nullable();$t->string('theme')->default('sea');$t->longText('photo')->nullable();$t->string('recovery')->nullable();$t->unsignedInteger('epoch')->default(0);});
 Schema::create('dm25',function($t){$t->id();$t->unsignedBigInteger('sender');$t->unsignedBigInteger('recipient');$t->text('body');$t->timestamp('created_at')->useCurrent();$t->index(['sender','recipient','id']);$t->index(['recipient','id']);});}
 function down():void{Schema::dropIfExists('dm25');Schema::dropIfExists('cards25');}
};
END25
cat > routes/social25.php <<'END25'
<?php
use Illuminate\Http\Request;
use Illuminate\Support\Facades\{DB,Route,Hash};
function member25($r){$a=account($r);abort_unless($a && $a->active,403);return $a->id;}
function card25($id){return DB::table('cards25')->find($id);}
function person25($id){abort_unless(DB::table('accounts')->where('active',1)->where('id',$id)->exists(),404);return card25($id);}
Route::get('/recover',fn()=>view('social25',['mode'=>'recover']));
Route::post('/recovery-key',function(Request $r){
 $id=member25($r);$r->validate(['current'=>'required|string|max:255']);
 $key=bin2hex(random_bytes(16));
 DB::transaction(function()use($r,$id,$key){$a=DB::table('accounts')->lockForUpdate()->find($id);
 if(!password_verify($r->current,$a->password))throw \Illuminate\Validation\ValidationException::withMessages(['current'=>'Mật khẩu chưa đúng.']);
 DB::table('cards25')->updateOrInsert(['id'=>$id],['recovery'=>hash('sha256',$key)]);});
 return response()->view('social25',['mode'=>'key','key'=>$key])->header('Cache-Control','no-store');
})->middleware('throttle:5,1');
Route::post('/recover',function(Request $r){
 $r->validate(['email'=>'required|email|max:255','code'=>'required|string|max:100','password'=>'required|string|min:10|max:72|confirmed']);
 $ok=DB::transaction(function()use($r){$a=DB::table('accounts')->where('active',1)->where('email',$r->email)->lockForUpdate()->first();
 if(!$a)return false;$c=DB::table('cards25')->lockForUpdate()->find($a->id);
 if(!$c?->recovery||!hash_equals($c->recovery,hash('sha256',strtolower(trim($r->code)))))return false;
 DB::table('accounts')->where('id',$a->id)->update(['password'=>Hash::make($r->password)]);
 DB::table('cards25')->where('id',$a->id)->update(['epoch'=>$c->epoch+1,'recovery'=>null]);return true;});
 if(!$ok)return back()->withErrors(['code'=>'Email hoặc mã khôi phục không đúng, hoặc mã đã được dùng.']);
 $r->session()->invalidate();$r->session()->regenerateToken();return redirect('/account')->with('done25','Đã đổi mật khẩu. Hãy đăng nhập và tạo mã mới.');
})->middleware('throttle:5,1');
Route::get('/member/{id}',function(Request $r,int $id){$me=member25($r);$card=person25($id);return view('social25',compact('me','card','id')+['mode'=>'profile']);})->whereNumber('id');
Route::post('/my-card',function(Request $r){$id=member25($r);
 $d=$r->validate(['nickname'=>'required|string|max:50','bio'=>'nullable|string|max:240','theme'=>'required|in:sea,iris,rose,forest','photo'=>'nullable|image|mimes:jpeg,png,webp|max:1024|dimensions:max_width=4096,max_height=4096']);
 unset($d['photo']);if($r->boolean('remove'))$d['photo']=null;
 if($f=$r->file('photo')){$mime=$f->getMimeType();abort_unless(in_array($mime,['image/jpeg','image/png','image/webp']),422);$d['photo']='data:'.$mime.';base64,'.base64_encode(file_get_contents($f->path()));}
 DB::table('cards25')->updateOrInsert(['id'=>$id],$d);return redirect('/account')->with('done25','Đã lưu trang cá nhân.');})->middleware('throttle:10,1');
Route::get('/messages',function(Request $r){if(!account($r))return view('social25',['mode'=>'guest']);$me=member25($r);$id=$r->integer('to');
 if($id){abort_if($id==$me,404);$card=person25($id);return response()->view('social25',compact('me','id','card')+['mode'=>'chat'])->header('Cache-Control','no-store');}
 $q=mb_substr($r->string('q')->toString(),0,50);
 $recent=DB::table('dm25')->where('sender',$me)->orWhere('recipient',$me)->selectRaw('CASE WHEN sender=? THEN recipient ELSE sender END AS peer, MAX(id) AS last_id',[$me])->groupBy('peer');
 $people=DB::table('accounts as a')->leftJoin('cards25 as c','a.id','=','c.id')->leftJoinSub($recent,'d','a.id','=','d.peer')->where('a.active',1)->where('a.id','!=',$me)->when($q!=='',fn($b)=>$b->where(fn($x)=>$x->where('c.nickname','like','%'.$q.'%')->orWhere('a.id',(int)ltrim($q,'#'))))->orderByDesc('d.last_id')->orderBy('a.id')->simplePaginate(12,['a.id','c.nickname','c.photo','d.last_id'])->withQueryString();
 return view('social25',compact('people','me','q')+['mode'=>'list']);});
Route::match(['GET','POST'],'/messages/{id}',function(Request $r,int $id){$me=member25($r);abort_if($me==$id,403);abort_unless(DB::table('accounts')->where('active',1)->where('id',$id)->exists(),404);
 if($r->isMethod('post')){$r->validate(['body'=>'required|string|max:1500']);DB::table('dm25')->insert(['sender'=>$me,'recipient'=>$id,'body'=>$r->body]);return response()->noContent();}
 $rows=DB::table('dm25')->where(fn($x)=>$x->where(['sender'=>$me,'recipient'=>$id])->orWhere(['sender'=>$id,'recipient'=>$me]))->orderByDesc('id')->limit(100)->get(['id','body','sender','created_at'])->reverse()->values();return response()->json($rows)->header('Cache-Control','private, no-store');})->whereNumber('id')->middleware('throttle:60,1');
END25
cat > app/Http/Middleware/Epoch25.php <<'END25'
<?php
namespace App\Http\Middleware;
class Epoch25 {
 public function handle($r,$next){
 $a=\account($r);
 if($a){$v=\Illuminate\Support\Facades\DB::table('cards25')->where('id',$a->id)->value('epoch')??0;
 if($v && (int)$r->session()->get('epoch25_'.$a->id,0)!==(int)$v){$r->session()->invalidate();$r->session()->regenerateToken();return $r->expectsJson()?response()->json([],401):redirect('/account');}}
 $out=$next($r);
 if($r->is('login','register') && ($b=\account($r)))$r->session()->put('epoch25_'.$b->id,\Illuminate\Support\Facades\DB::table('cards25')->where('id',$b->id)->value('epoch')??0);
 return $out;
 }
}
END25
cat > resources/views/card25.blade.php <<'END25'
<section class="panel card25">
<div class="sky25 {{ $card->theme??'sea' }}"><span>✦　·　✧</span></div>
<div class="face25">@if(!empty($card->photo))<img src="{{ $card->photo }}" alt="Ảnh đại diện">@else{{ mb_substr($card->nickname??'HL',0,2) }}@endif</div>
<h2>{{ $card->nickname??'Thành viên' }} <small>#{{ $id }}</small></h2><p>{{ $card->bio??'' }}</p>
@if($me!=$id)<a href="/messages?to={{ $id }}">Nhắn tin riêng ↗</a>
@else
<div class="row25"><a href="/messages">Tin nhắn riêng</a><a href="/member/{{ $id }}">Xem hồ sơ</a></div>
<details><summary>Chỉnh sửa trang cá nhân</summary>
<form class="edit25" action="/my-card" enctype="multipart/form-data" method="post">@csrf
<label>Tên hiển thị<input name="nickname" required maxlength="50" value="{{ old('nickname',$card->nickname??'') }}"></label>
<label>Giới thiệu<textarea name="bio" maxlength="240">{{ old('bio',$card->bio??'') }}</textarea></label>
<label>Màu ảnh bìa<select name="theme" onchange="this.closest('.card25').querySelector('.sky25').className='sky25 '+this.value">@foreach(['sea'=>'Biển xanh','iris'=>'Tím thiên hà','rose'=>'Hồng hoàng hôn','forest'=>'Rừng thông'] as $k=>$label)<option value="{{ $k }}" @selected(($card->theme??'sea')==$k)>{{ $label }}</option>@endforeach</select></label>
<label>Ảnh đại diện · JPG, PNG, WebP tối đa 1 MB<input type="file" name="photo" accept="image/jpeg,image/png,image/webp"></label>
@if(!empty($card->photo))<label><input style="width:auto" type="checkbox" name="remove" value="1"> Gỡ ảnh hiện tại</label>@endif
<small>Thành viên khác có thể xem tên, ảnh và giới thiệu của bạn.</small><button>Lưu hồ sơ</button></form></details>
<details><summary>Mã khôi phục mật khẩu</summary><p>Tạo và cất mã trước khi quên mật khẩu. Mỗi mã chỉ dùng một lần. Tạo mã mới sẽ thay thế mã cũ.</p><form class="edit25" method="post" action="/recovery-key">@csrf<label>Mật khẩu hiện tại<input type="password" name="current" autocomplete="current-password" required></label><button>Tạo mã khôi phục</button></form></details>
@endif
</section>
END25
cat > resources/views/account25.blade.php <<'END25'
<link rel="stylesheet" href="/social25.css">
@if(session('done25'))<p class="notice" role="status">{{ session('done25') }}</p>@endif
@if(account(request()))
@php($uid25=account(request())->id)
@include('card25',['id'=>$uid25,'me'=>$uid25,'card'=>card25($uid25)])
@else
<script>document.addEventListener('DOMContentLoaded',()=>{let f=document.querySelector('form[action="/login"]');if(f){let a=document.createElement('a');a.href='/recover';a.textContent='Quên mật khẩu?';a.style.color='var(--accent)';f.append(a)}})</script>
@endif
END25
cat > resources/views/social25.blade.php <<'END25'
<!doctype html><html lang="vi"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="referrer" content="no-referrer"><title>Tài khoản · Học Liệu</title><script src="/theme.js"></script><link rel="stylesheet" href="/style.css?v=room23"><link rel="stylesheet" href="/social25.css"><script>if(self!==top)document.documentElement.classList.add('mini')</script></head><body><main class="space25">
<a class="back25" href="/account">← Tài khoản</a>
@if($errors->any())<p role="alert">{{ $errors->first() }}</p>@endif
@if($mode==='recover')<section class="panel"><h2>Quên mật khẩu?</h2><p>Dùng mã đã lưu từ mục Tài khoản. Nếu chưa tạo mã, hãy liên hệ quản trị viên để được hỗ trợ xác minh.</p><form class="edit25" method="post" action="/recover">@csrf<label>Email đã đăng ký<input type="email" required name="email"></label><label>Mã khôi phục<input name="code" required autocomplete="off"></label><label>Mật khẩu mới · 10–72 ký tự<input type="password" name="password" autocomplete="new-password" minlength="10" maxlength="72" required></label><label>Nhập lại mật khẩu mới<input type="password" name="password_confirmation" autocomplete="new-password" required></label><button>Đặt lại mật khẩu</button></form></section>
@elseif($mode==='key')<section class="panel"><h2>Mã khôi phục của bạn</h2><p>Hãy lưu mã ở nơi an toàn ngay bây giờ. Không gửi mã cho người khác.</p><code>{{ $key }}</code><p><a href="/account">Đã lưu mã</a></p></section>
@elseif($mode==='guest')<p><a target="_top" href="/account">Đăng nhập để nhắn tin riêng →</a></p>
@elseif($mode==='profile')@include('card25')
@elseif($mode==='list')<h3>Tin nhắn riêng</h3><form class="row25" action="/messages"><input name="q" aria-label="Tìm thành viên" placeholder="Tên hiển thị hoặc mã số" value="{{ $q }}"><button>Tìm</button></form>
@forelse($people as $u)<a class="person25" href="/messages?to={{ $u->id }}"><span class="face25">@if($u->photo)<img alt="" src="{{ $u->photo }}">@else{{ mb_substr($u->nickname??'HL',0,2) }}@endif</span><span>{{ $u->nickname??'Thành viên' }} #{{ $u->id }}<br><small>{{ $u->last_id?'Tiếp tục trò chuyện':'Nhắn tin' }}</small></span></a>@empty<p>Chưa tìm thấy thành viên.</p>@endforelse
<div class="row25">@if($people->previousPageUrl())<a href="{{ $people->previousPageUrl() }}">← Trước</a>@endif @if($people->nextPageUrl())<a href="{{ $people->nextPageUrl() }}">Tiếp →</a>@endif</div>
@else<div class="row25"><a href="/messages">←</a><a href="/member/{{ $id }}">{{ $card->nickname??'Thành viên' }} #{{ $id }} ↗</a></div><small>Riêng tư · 100 tin gần nhất</small><div id="log25" role="log" data-me="{{ $me }}"></div><form id="send25" class="row25" method="post" action="/messages/{{ $id }}">@csrf<input name="body" maxlength="1500" placeholder="Nhập tin nhắn…" aria-label="Tin nhắn riêng" required autocomplete="off"><button>Gửi</button></form><small id="err25" role="status"></small><script src="/dm25.js"></script>
@endif</main></body></html>
END25
cat > public/social25.css <<'END25'
.space25{width:min(100%,620px);margin:auto;padding:16px;box-sizing:border-box;overflow-wrap:anywhere}.mini .back25{display:none}.card25{overflow:hidden;overflow-wrap:anywhere}.card25 .sky25{height:130px;border-radius:16px;background:radial-gradient(circle at 80% 40%,#fff 0 12px,#ffffff30 13px,transparent 65px),linear-gradient(125deg,#07335e,#009993);color:white;font-size:30px;padding:20px;box-sizing:border-box}.sky25.iris{background:linear-gradient(120deg,#32235c,#9582ff)}.sky25.rose{background:linear-gradient(120deg,#a33067,#ffb58f)}.sky25.forest{background:linear-gradient(120deg,#004846,#78ba86)}.face25{display:grid;place-items:center;background:#d1f6ff;color:#074858;font-weight:bold;width:88px;height:88px;border-radius:50%;border:4px solid var(--surface);overflow:hidden;margin:-43px 0 0 18px;position:relative;flex:none}.face25 img{width:100%;height:100%;object-fit:cover;position:absolute}.card25 h2{margin:10px 0}.card25 details,.person25{border-top:1px solid var(--line);padding:14px 0;margin-top:10px}.card25 summary,.space25 a,.card25 a{cursor:pointer;color:var(--accent);font-weight:650}.edit25,.edit25 label{display:grid;gap:10px;min-width:0}.edit25{margin-top:16px;max-width:540px}.edit25 input,.edit25 textarea,.edit25 select,.row25 input{min-width:0;width:100%;box-sizing:border-box}.person25,.row25{display:flex;gap:12px;align-items:center;text-decoration:none}.row25 button{flex:none;width:auto}.card25 .row25{flex-wrap:wrap}.person25 .face25{width:44px;height:44px;margin:0;border:0}.person25:hover{background:color-mix(in srgb,var(--accent) 7%,transparent)}#log25{height:clamp(150px,calc(100dvh - 200px),520px);overflow:auto;display:flex;flex-direction:column;gap:10px;padding:12px 0}#log25 div{align-self:flex-start;background:var(--surface);border:1px solid var(--line);border-radius:17px 17px 17px 4px;padding:10px 14px;max-width:82%;white-space:pre-wrap}#log25 .mine{align-self:flex-end;background:#006979;color:white;border-radius:17px 17px 4px 17px}#log25 small{display:block;font-size:11px;color:inherit;opacity:.8}
END25
cat > public/dm25.js <<'END25'
const f=document.querySelector('#send25'),log=document.querySelector('#log25'),err=document.querySelector('#err25'),btn=f.querySelector('button'),headers={Accept:'application/json'};let last=-1,seq=0;
async function load(){let n=++seq;try{let r=await fetch(f.action,{headers,cache:'no-store'});if(!r.ok)throw Error();let a=await r.json();if(n!==seq)return;let id=a.at(-1)?.id||0;if(last===id)return;let scroll=last<0||log.scrollHeight-log.clientHeight-log.scrollTop<70;last=id;log.textContent=id?'':'Hãy gửi lời chào đầu tiên.';for(let m of a){let d=document.createElement('div'),s=document.createElement('small');d.textContent=m.body;if(m.sender==log.dataset.me)d.className='mine';s.textContent=new Date(m.created_at.replace(' ','T')+'Z').toLocaleString('vi-VN',{hour:'2-digit',minute:'2-digit',day:'numeric',month:'numeric'});d.append(s);log.append(d)}if(scroll)log.scrollTop=log.scrollHeight}catch{err.textContent='Không tải được tin nhắn. Hãy tải lại trang.'}}
f.onsubmit=async e=>{e.preventDefault();if(btn.disabled)return;btn.disabled=true;err.textContent='';let v=f.elements.body;v.readOnly=true;try{let r=await fetch(f.action,{method:'POST',headers,body:new FormData(f)});if(r.status!==204)throw Error();v.value='';await load();log.scrollTop=log.scrollHeight}catch{err.textContent='Chưa gửi được. Vui lòng thử lại.'}finally{btn.disabled=false;v.readOnly=false;v.focus()}};load();setInterval(()=>{if(!document.hidden)load()},6000)
END25
cat >> routes/web.php <<'END25'

require __DIR__.'/social25.php';
app('router')->pushMiddlewareToGroup('web',\App\Http\Middleware\Epoch25::class);
END25
sed -i '/<main class="wrap">/a @include("account25")' resources/views/account.blade.php
grep -q account25 resources/views/account.blade.php
sed -i 's/data-chat="discussion"/data-chat="messages"/g;s/Thảo luận/Tin nhắn riêng/g' resources/views/hldock.blade.php
php -l routes/social25.php
php -l routes/web.php
php -l app/Http/Middleware/Epoch25.php
php -l database/migrations/2026_12_14_000008_social25.php
SOCIAL25

RUN <<'MENU26'
set -e
cat > resources/views/card25.blade.php <<'END25'
<section class="panel card25">
<div class="sky25 {{ $card->theme??'sea' }}"><span>✦　·　✧</span></div>
<div class="face25">@if(!empty($card->photo))<img src="{{ $card->photo }}" alt="Ảnh đại diện">@else{{ mb_substr($card->nickname??'HL',0,2) }}@endif</div>
<h2>{{ $card->nickname??'Thành viên' }} <small>#{{ $id }}</small></h2><p>{{ $card->bio??'' }}</p>
@if($me!=$id)<a href="/messages?to={{ $id }}">Nhắn tin riêng ↗</a>
@else
<details id="opts26"><summary aria-label="Tùy chọn hồ sơ" title="Tùy chọn hồ sơ">•••</summary><div id="list26">
<a href="/member/{{ $id }}">Xem hồ sơ</a><a href="/messages">Tin nhắn riêng</a>
<button type="button" data-popup="edit26">Chỉnh sửa trang cá nhân</button>
<button type="button" data-popup="key26">Mã khôi phục mật khẩu</button>
@if(request()->is('account'))<div id="out26"></div>@endif
</div></details>
<script>document.addEventListener('DOMContentLoaded',()=>{const m=document.getElementById('opts26'),out=document.getElementById('out26'),f=document.querySelector('form[action="/logout"]');if(out&&f){const box=f.parentElement;if(box.matches('.panel')&&box.children.length===3&&box.firstElementChild.matches('h2')&&box.children[1].matches('p')){const label=document.createElement('small');label.textContent=box.firstElementChild.textContent+' · '+box.children[1].textContent;label.className='identity26';out.append(label);box.hidden=true;box.style.display='none'}out.append(f)}m.querySelectorAll('[data-popup]').forEach(b=>b.onclick=()=>{m.open=false;document.getElementById(b.dataset.popup).showModal()});document.addEventListener('click',e=>{if(!m.contains(e.target))m.open=false});document.addEventListener('keydown',e=>{if(e.key==='Escape'&&m.open){m.open=false;m.querySelector('summary').focus()}})})</script>
<dialog class="modal26" id="edit26" aria-label="Chỉnh sửa trang cá nhân"><form method="dialog"><button aria-label="Đóng">×</button></form><h3>Chỉnh sửa trang cá nhân</h3>
<form class="edit25" action="/my-card" enctype="multipart/form-data" method="post">@csrf
<label>Tên hiển thị<input name="nickname" required maxlength="50" value="{{ old('nickname',$card->nickname??'') }}"></label>
<label>Giới thiệu<textarea name="bio" maxlength="240">{{ old('bio',$card->bio??'') }}</textarea></label>
<label>Màu ảnh bìa<select name="theme" onchange="this.closest('.card25').querySelector('.sky25').className='sky25 '+this.value">@foreach(['sea'=>'Biển xanh','iris'=>'Tím thiên hà','rose'=>'Hồng hoàng hôn','forest'=>'Rừng thông'] as $k=>$label)<option value="{{ $k }}" @selected(($card->theme??'sea')==$k)>{{ $label }}</option>@endforeach</select></label>
<label>Ảnh đại diện · JPG, PNG, WebP tối đa 1 MB<input type="file" name="photo" accept="image/jpeg,image/png,image/webp"></label>
@if(!empty($card->photo))<label><input style="width:auto" type="checkbox" name="remove" value="1"> Gỡ ảnh hiện tại</label>@endif
<small>Thành viên khác có thể xem tên, ảnh và giới thiệu của bạn.</small><button>Lưu hồ sơ</button></form></dialog>
<dialog class="modal26" id="key26" aria-label="Mã khôi phục mật khẩu"><form method="dialog"><button aria-label="Đóng">×</button></form><h3>Mã khôi phục mật khẩu</h3><p>Tạo và cất mã trước khi quên mật khẩu. Mỗi mã chỉ dùng một lần. Tạo mã mới sẽ thay thế mã cũ.</p><form class="edit25" method="post" action="/recovery-key">@csrf<label>Mật khẩu hiện tại<input type="password" name="current" autocomplete="current-password" required></label><button>Tạo mã khôi phục</button></form></dialog>
@endif
</section>
END25
cat >> public/social25.css <<'END25'

.panel.card25{position:relative;overflow:visible}.sky25{position:relative}.card25 #opts26{position:absolute;right:clamp(24px,4vw,42px);top:clamp(24px,4vw,42px);z-index:8;margin:0;padding:0;border:0}.card25 #opts26 summary{display:grid;place-items:center;list-style:none;color:white;background:#08253fcc;border:1px solid #ffffff66;border-radius:50%;width:42px;height:42px;letter-spacing:2px;padding:0}.card25 #opts26 summary::-webkit-details-marker{display:none}#opts26 summary:hover,#opts26[open] summary{background:#073450}#list26{position:absolute;right:0;top:50px;background:var(--surface);background-color:color-mix(in srgb,var(--surface) 98%,var(--ink));backdrop-filter:blur(22px);color:var(--ink);border:1px solid var(--line);border-radius:16px;padding:7px;width:min(265px,calc(100vw - 85px));max-height:60dvh;overflow:auto;box-shadow:0 12px 34px #00162d35}#list26 :is(button,a){display:block;width:100%;box-sizing:border-box;padding:11px 12px;text-align:left;font-size:15px;font-weight:600;color:inherit;background:transparent;text-decoration:none;border:none;border-radius:10px;box-shadow:none;line-height:1.4}#list26 :is(button,a):hover{background:color-mix(in srgb,var(--accent) 12%,transparent);color:var(--accent)}#out26 form{margin:0;display:block}#out26 button{color:var(--accent)}.identity26{display:block;font-size:13px;overflow-wrap:anywhere;padding:10px 12px 0;border-top:1px solid var(--line)}.modal26{background:var(--surface);color:var(--ink);border:1px solid var(--line);border-radius:20px;width:min(480px,92vw);box-sizing:border-box;padding:22px;max-height:86dvh;overflow:auto;backdrop-filter:blur(30px)}.modal26::backdrop{background:#00112699}.modal26 h3{margin:5px 0 18px}.modal26 form[method=dialog]{float:right;margin:0}.modal26 form[method=dialog] button{background:transparent;color:var(--ink);font-size:24px;padding:0 8px}
END25
sed -i 's/social25.css/social25.css?v=26/g' resources/views/account25.blade.php resources/views/social25.blade.php
MENU26

RUN <<'PROFILE27'
set -e
cat > resources/views/home27.blade.php <<'END25'
@php
$author27=card25($account->id);
$states=['paid'=>'Đã thanh toán','pending'=>'Chờ thanh toán','cancelled'=>'Đã hủy','placed_demo'=>'Chờ đóng gói','packing'=>'Đang đóng gói','shipped'=>'Đã gửi','delivered'=>'Đã giao'];
$recent27=DB::table('shop_orders as s')->join('orders as o','o.id','=','s.order_id')->where('o.account_id',$account->id)->select('s.*')->orderByDesc('s.id')->limit(3)->get();
$classes27=DB::table('lesson_bookings as b')->join('lessons as l','b.lesson_id','=','l.id')->where('b.account_id',$account->id)->orderByRaw('CASE WHEN l.starts_at >= ? THEN 0 ELSE 1 END',[now()->subHour()])->orderBy('l.starts_at')->limit(3)->get(['l.id','l.title','l.starts_at']);
$swap27=request('articles')==='exchange';
$posts27=DB::table($swap27?'exchange_posts':'discussions')->where('account_id',$account->id)->orderByDesc('id')->simplePaginate(6)->withQueryString();
@endphp
<div class="home27"><div><section class="panel"><h2>Bài viết của tôi</h2><nav class="tabs27"><a aria-current="{{ $swap27?'false':'page' }}" href="/account#posts27">Thảo luận</a><a aria-current="{{ $swap27?'page':'false' }}" href="/account?articles=exchange#posts27">Trao đổi</a></nav>
<div id="posts27"></div><a class="create27" href="{{ $swap27?'/exchange':'/discussion' }}">＋ {{ $swap27?'Đăng tin trao đổi':'Viết bài thảo luận' }}</a>
@forelse($posts27 as $post27)
<article><small>{{ $author27?->nickname??'Thành viên' }} · {{ \Carbon\Carbon::parse($post27->created_at,'UTC')->timezone('Asia/Ho_Chi_Minh')->format('H:i · d/m/Y') }}</small>
@if($swap27)<h3>{{ $post27->title }}</h3>@endif
<p style="white-space:pre-wrap">{{ $post27->body }}</p><a href="{{ $swap27?'/exchange?mine=1&item='.$post27->id:'/discussion#post-'.$post27->id }}">Xem bài viết →</a></article>
@empty<p class="quiet27">{{ $swap27?'Bạn chưa đăng tin trao đổi.':'Bạn chưa đăng bài thảo luận.' }}</p>@endforelse
<nav class="tabs27">@if($posts27->previousPageUrl())<a href="{{ $posts27->previousPageUrl() }}#posts27">← Trước</a>@endif @if($posts27->nextPageUrl())<a href="{{ $posts27->nextPageUrl() }}#posts27">Tiếp →</a>@endif</nav>
</section></div>
<aside><section class="panel"><h3>Đơn hàng gần đây</h3>
@forelse($recent27 as $o27)<a class="line27" href="/orders"><small>Đơn #{{ $o27->order_id }} · {{ $states[$o27->status]??$o27->status }}</small>{{ $o27->shop_name }}</a>@empty<p>Bạn chưa có đơn hàng.</p>@endforelse<a href="/orders">Xem tất cả đơn hàng →</a></section>
<section class="panel"><h3>Lớp đã đăng ký</h3>@forelse($classes27 as $c27)<a class="line27" href="/class/{{ $c27->id }}"><small>{{ \Carbon\Carbon::parse($c27->starts_at,'UTC')->timezone('Asia/Ho_Chi_Minh')->format('d/m/Y · H:i') }}</small>{{ $c27->title }}</a>@empty<p>Bạn chưa đăng ký lớp nào.</p>@endforelse<a href="/study#lop">Xem lịch học →</a></section></aside></div>
END25
cat > resources/views/look27.blade.php <<'END25'
.home27{display:grid;grid-template-columns:minmax(0,2fr) minmax(0,1fr);gap:18px;align-items:start;overflow-wrap:anywhere}.home27 .panel{margin:0 0 16px;padding:clamp(16px,2vw,24px)}.home27 :is(h2,h3){margin:0 0 14px}.home27 h2{font-size:23px}.home27 h3{font-size:18px}.home27 a,.orders27 a{color:var(--accent);font-weight:650;text-decoration:none}.home27 a:hover{text-decoration:underline}.tabs27,.orders27{display:flex;gap:10px;flex-wrap:wrap;align-items:center}.tabs27 a,.create27{display:block;padding:9px 15px;border-radius:18px;background:color-mix(in srgb,var(--accent) 8%,transparent)}.tabs27 a[aria-current=page]{background:var(--accent);color:var(--button-ink,#fff)}.create27{margin:16px 0;border:1px solid var(--line);border-radius:14px;padding:15px}.home27 article,.home27 .line27{display:grid;gap:5px;border-top:1px solid var(--line);padding:14px 0;color:var(--ink)}.home27 .line27 small{color:var(--accent)}.home27 aside a{font-size:14px}.home27 p{margin:8px 0 14px}.orders27{justify-content:space-between;margin-bottom:16px}.orders27 h2{margin:0}.quiet27{padding:24px 0;text-align:center;color:var(--muted)}@media(max-width:850px){.home27{grid-template-columns:minmax(0,1fr);gap:0}}
END25
cat >> routes/web.php <<'END25'

foreach(\Illuminate\Support\Facades\Route::getRoutes()->getRoutes() as $original27){
 if($original27->uri()==='account' && in_array('GET',$original27->methods())){
 \Illuminate\Support\Facades\Route::get('/orders',$original27->getAction('uses'));break;
 }
}
END25
cat > /tmp/layout27.php <<'END25'
<?php
$d='resources/views/';$f=$d.'account.blade.php';$s=file_get_contents($f);
$s=str_replace('@include("account25")',<<<'B27'
<style>@include('look27')</style>
@if(request()->is('orders'))
<div class="orders27"><h2>Đơn hàng của tôi</h2><a href="/account">← Hồ sơ</a><a href="/cart">Giỏ hàng →</a></div>
@elseif(request()->boolean('inbox') && $account)
<a href="/account">← Hồ sơ</a>
@else
@include('account25')
@if($account)
@include('home27')
@endif
@endif
B27,$s);
foreach(['~<section\b(?:(?!</?section).)*?Đơn theo gian hàng.*?</section>~isu'=>"request()->is('orders')",'~<section\b(?:(?!</?section).)*?Đánh giá sản phẩm đã nhận.*?</section>~isu'=>"request()->is('orders')"] as $pat=>$cond){
$s=preg_replace_callback($pat,fn($m)=>"\n@if(".$cond.")\n".$m[0]."\n@endif\n",$s,1,$count);if(!$count){preg_match_all('~<section[^>]*>|<h2>[^<]*~',$s,$tags);echo 'MISSING27 '.implode('|',$tags[0]);exit(3);}}
$s=str_replace('</main>',<<<'B27'
@if($account && (request()->is('orders') || request()->boolean('inbox')))
<script>document.querySelector('form[action="/logout"]')?.closest('section')?.setAttribute('hidden','')</script>
@endif
<script>if(location.hash==='#messages'&&!location.search.includes('inbox=1'))location.replace('/account?inbox=1#messages')</script>
</main>
B27,$s);$s=preg_replace_callback('~@include\([^\n)]*(?:message|chat|inbox)[^\n)]*\)~i',fn($m)=>"\n@if(request()->boolean('inbox'))\n".$m[0]."\n@endif\n",$s);
$s=str_replace('</main>',"<script>if(!location.search.includes('inbox=1'))document.getElementById('messages')?.remove()</script></main>",$s);file_put_contents($f,$s);
$f=$d.'rail9.blade.php';$s=file_get_contents($f);$s=str_replace('<a href="/cart">','<a href="/orders"><span><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><rect x="4" y="3" width="16" height="18" rx="3"/><path d="M8 8h8M8 12h8M8 16h5"/></svg></span>Đơn hàng</a><a href="/cart">',$s);file_put_contents($f,$s);
$f=$d.'card25.blade.php';$s=file_get_contents($f);file_put_contents($f,str_replace('<a href="/messages">Tin nhắn riêng</a>','<a href="/messages">Tin nhắn riêng</a><a href="/orders">Đơn hàng</a><a href="/account?inbox=1#messages">Tin nhắn giao dịch</a>',$s));
$f=$d.'hlinbox.blade.php';file_put_contents($f,str_replace('class="panel hlUpdate" href="/account"','class="panel hlUpdate" href="/orders"',file_get_contents($f)));
$f=$d.'hlnav.blade.php';file_put_contents($f,str_replace('<a href="/notifications">','<a href="/orders">Đơn hàng</a><a href="/notifications">',file_get_contents($f)));
END25
php /tmp/layout27.php
php -l routes/web.php
php artisan view:cache && php artisan view:clear
PROFILE27

RUN <<'AVATAR30'
set -e
cat > resources/views/card25.blade.php <<'END25'
<section class="panel card25">
<div class="sky25 {{ $card->theme??'sea' }}"><span>✦　·　✧</span></div>
<div class="face25">@if(!empty($card->photo))<img src="{{ $card->photo }}" alt="Ảnh đại diện">@else{{ mb_substr($card->nickname??'HL',0,2) }}@endif</div>
<h2>{{ $card->nickname??'Thành viên' }} <small>#{{ $id }}</small></h2><p>{{ $card->bio??'' }}</p>
@if($me!=$id)<a href="/messages?to={{ $id }}">Nhắn tin riêng ↗</a>
@else
<details id="opts26"><summary aria-label="Tùy chọn hồ sơ" title="Tùy chọn hồ sơ">•••</summary><div id="list26">
<a href="/member/{{ $id }}">Xem hồ sơ</a><a href="/messages">Tin nhắn riêng</a>
<button type="button" data-popup="edit26">Chỉnh sửa trang cá nhân</button>
<button type="button" data-popup="key26">Mã khôi phục mật khẩu</button>
@if(request()->is('account'))<div id="out26"></div>@endif
</div></details>
<script>document.addEventListener('DOMContentLoaded',()=>{const m=document.getElementById('opts26'),out=document.getElementById('out26'),f=document.querySelector('form[action="/logout"]');if(out&&f){const box=f.parentElement;if(box.matches('.panel')&&box.children.length===3&&box.firstElementChild.matches('h2')&&box.children[1].matches('p')){const label=document.createElement('small');label.textContent=box.firstElementChild.textContent+' · '+box.children[1].textContent;label.className='identity26';out.append(label);box.hidden=true;box.style.display='none'}out.append(f)}m.querySelectorAll('[data-popup]').forEach(b=>b.onclick=()=>{m.open=false;document.getElementById(b.dataset.popup).showModal()});document.addEventListener('click',e=>{if(!m.contains(e.target))m.open=false});document.addEventListener('keydown',e=>{if(e.key==='Escape'&&m.open){m.open=false;m.querySelector('summary').focus()}})})</script>
<dialog class="modal26" id="edit26" aria-label="Chỉnh sửa trang cá nhân"><form method="dialog"><button aria-label="Đóng">×</button></form><h3>Chỉnh sửa trang cá nhân</h3>
<form class="edit25" action="/my-card" enctype="multipart/form-data" method="post">@csrf
<label>Tên hiển thị<input name="nickname" placeholder="Thành viên" maxlength="50" value="{{ old('nickname',$card->nickname??'') }}"></label>
<label>Giới thiệu<textarea name="bio" maxlength="240">{{ old('bio',$card->bio??'') }}</textarea></label>
<label>Màu ảnh bìa<select name="theme" onchange="this.closest('.card25').querySelector('.sky25').className='sky25 '+this.value">@foreach(['sea'=>'Biển xanh','iris'=>'Tím thiên hà','rose'=>'Hồng hoàng hôn','forest'=>'Rừng thông'] as $k=>$label)<option value="{{ $k }}" @selected(($card->theme??'sea')==$k)>{{ $label }}</option>@endforeach</select></label>
<label>Ảnh đại diện · Tối đa 15 MB<input type="file" name="photo" accept="image/jpeg,image/png,image/webp,image/avif,image/heic,image/heif"></label><small>JPG, PNG, WebP hoặc AVIF. Ảnh được cắt vuông ở giữa và thu nhỏ tự động.</small><img hidden id="preview30" alt="Ảnh đại diện mới" style="width:104px;height:104px;border-radius:50%;margin:auto"><span role="status" id="hint30" style="font-size:14px"></span>
@if(!empty($card->photo))<label><input style="width:auto" type="checkbox" name="remove" value="1"> Gỡ ảnh hiện tại</label>@endif
<small>Thành viên khác có thể xem tên, ảnh và giới thiệu của bạn.</small><button>Lưu hồ sơ</button></form></dialog><script src="/avatar30.js" defer></script>
<dialog class="modal26" id="key26" aria-label="Mã khôi phục mật khẩu"><form method="dialog"><button aria-label="Đóng">×</button></form><h3>Mã khôi phục mật khẩu</h3><p>Tạo và cất mã trước khi quên mật khẩu. Mỗi mã chỉ dùng một lần. Tạo mã mới sẽ thay thế mã cũ.</p><form class="edit25" method="post" action="/recovery-key">@csrf<label>Mật khẩu hiện tại<input type="password" name="current" autocomplete="current-password" required></label><button>Tạo mã khôi phục</button></form></dialog>
@endif
</section>
END25
cat > public/avatar30.js <<'END25'
(()=>{
const d=document.getElementById('edit26');if(!d)return;
const f=d.querySelector('.edit25'),input=f.elements.photo,msg=d.querySelector('#hint30'),preview=d.querySelector('#preview30'),button=f.querySelector('button'),remove=f.querySelector('[name=remove]');let seq=0,ready=null;
function note(text,bad=false){msg.textContent=text;msg.style.color=bad?'var(--ink)':'var(--accent)';msg.style.fontWeight=bad?'700':'500'}
function clear(){seq++;ready=null;input.value='';button.disabled=false;preview.hidden=true;preview.removeAttribute('src');note('')}
d.addEventListener('close',clear);remove?.addEventListener('change',()=>{if(remove.checked)clear()});
input.onchange=async()=>{let file=input.files[0],n=++seq;ready=null;preview.hidden=true;button.disabled=true;let url;
try{if(!file){clear();return}if(remove)remove.checked=false;
if(file.size>15*1024*1024)throw Error('Ảnh vượt 15 MB. Hãy chọn ảnh nhỏ hơn.');
if(!/^(image\/(jpeg|png|webp|avif|heic|heif))$/i.test(file.type)&&!(/\.(jpe?g|png|webp|avif|heic|heif)$/i.test(file.name)&&!file.type))throw Error('Định dạng không hỗ trợ. Hãy chọn JPG, PNG hoặc WebP.');
note('Đang xử lý ảnh…');const img=new Image();url=URL.createObjectURL(file);img.src=url;try{await img.decode()}catch{throw Error('Trình duyệt không đọc được ảnh này. Hãy thử bản JPG hoặc PNG.')}
if(n!==seq)return;let c=document.createElement('canvas'),side=Math.min(img.naturalWidth,img.naturalHeight);c.width=c.height=Math.min(640,side);let ctx=c.getContext('2d');ctx.fillStyle='#e3f6fa';ctx.fillRect(0,0,c.width,c.height);ctx.imageSmoothingQuality='high';ctx.drawImage(img,(img.naturalWidth-side)/2,(img.naturalHeight-side)/2,side,side,0,0,c.width,c.height);
let blob=await new Promise(ok=>c.toBlob(ok,'image/jpeg',.88));if(n!==seq)return;if(!blob||blob.size>1048576)throw Error('Không thể thu nhỏ ảnh. Hãy chọn ảnh khác.');ready=blob;preview.src=c.toDataURL('image/jpeg',.88);preview.hidden=false;note('Ảnh xem trước · '+Math.ceil(blob.size/1024)+' KB. Bấm Lưu hồ sơ để áp dụng.');
}catch(e){if(n===seq){input.value='';note(e.message,true)}}finally{if(url)URL.revokeObjectURL(url);if(n===seq)button.disabled=false}};
f.onsubmit=async ev=>{ev.preventDefault();if(button.disabled)return;if(input.files.length&&!ready){note('Vui lòng chọn lại ảnh.',true);return}let body=new FormData(f);body.delete('photo');if(ready)body.append('photo',ready,'avatar.jpg');button.disabled=true;input.disabled=true;note('Đang lưu…');try{let res=await fetch(f.action,{method:'POST',headers:{Accept:'application/json'},body});if(res.status===419||res.status===403)throw Error('Phiên đăng nhập đã hết. Hãy đăng nhập lại.');if(res.status===429)throw Error('Vui lòng thử lại sau một phút.');if(res.status===422)throw Error('Kiểm tra lại tên (tối đa 50 ký tự), giới thiệu (240 ký tự) và ảnh.');if(!res.ok||res.redirected||!(await res.json()).saved)throw Error('Chưa lưu được hồ sơ. Hãy thử lại.');location.assign('/account')}catch(e){note(e.message,true);button.disabled=false;input.disabled=false}};
})();
END25
sed -i "s/'nickname'=>'required|string|max:50'/'nickname'=>'nullable|string|max:50'/;s/return redirect('\/account')->with('done25','Đã lưu trang cá nhân.');/if(\$r->expectsJson())return response()->json(['saved'=>true]);return redirect('\/account')->with('done25','Đã lưu trang cá nhân.');/" routes/social25.php
grep -q "'saved'=>true" routes/social25.php
php -l routes/social25.php
php artisan view:cache && php artisan view:clear
AVATAR30


# Product thumbnails in buyer and shop order summaries
RUN <<'ORDER31'
set -eu
cat > resources/views/order31.blade.php <<'LINES31'
@foreach($details31->get($shopKey31, []) as $row31)
<div style="display:flex;align-items:center;flex-wrap:wrap;gap:14px;padding:14px 0;border-top:1px solid #8099ac55">
@if(isset($row31->cover) && $row31->cover>=0 && $row31->cover<9)
<span role="img" aria-label="{{ $row31->name }}" style="flex:none;width:80px;height:100px;border-radius:6px;background:url('/textbooks.png') {{ [71,471,878][$row31->cover%3]/934*100 }}% {{ [21,425,830][intdiv($row31->cover,3)]/854*100 }}% / 391.875% 313.5% no-repeat"></span>
@else
<span style="width:80px;text-align:center;font-size:13px">Chưa có ảnh</span>
@endif
<div style="flex:1 1 145px;overflow-wrap:anywhere"><strong>{{ $row31->name }}</strong><div style="margin-top:6px">SL {{ $row31->quantity }} × {{ number_format($row31->price,0,',','.') }} ₫</div></div>
<strong style="margin-left:auto">{{ number_format($row31->price*$row31->quantity,0,',','.') }} ₫</strong>
</div>
@endforeach
LINES31
php <<'PHP31'
<?php
$query=<<<'QUERY'
<?php
$details31 = DB::table('order_items as i')->leftJoin('variants as v','v.id','=','i.variant_id')->leftJoin('products as p','p.id','=','v.product_id')->whereIn('i.shop_order_id',$source31->pluck('id'))->select('i.*','p.cover')->orderBy('i.id')->get()->groupBy('shop_order_id');
?>
QUERY;
$actions=<<<'ACTIONS'
@if($order->payment==='vnpay' && !$order->paid_at && $suborders->contains('status','pending') && vnpReady())
<a class="button" href="/pay/{{ $order->id }}">Thanh toán ngay</a>
@endif
@if($order->payment==='cod' && $suborders->isNotEmpty() && $suborders->every(fn($row)=>$row->status==='placed_demo'))
<form method="post" action="/cancel/{{ $order->id }}" onsubmit="return confirm('Hủy toàn bộ đơn hàng này?')">@csrf
<button>Hủy toàn bộ đơn #{{ $order->id }}</button></form>
@endif
ACTIONS;
foreach(['account','market'] as $view){
 $file="resources/views/$view.blade.php";
 $s=file_get_contents($file);
 $cart=$view==='market';
 $anchor=$cart?'@foreach ($suborders as $suborder)':'@forelse ($orders as $order)';
 if(substr_count($s,$anchor)!==1)throw new Exception($view.' missing order loop');
 $s=str_replace($anchor,str_replace('$source31',$cart?'$suborders':'$orders',$query)."\n".$anchor,$s);
 $start=strpos($s,$cart?$anchor:"@foreach(DB::table('order_items')");
 if($start===false)throw new Exception('Missing items');
 $end=strpos($s,'@endforeach',$start);
 if($end===false)throw new Exception('Missing loop end');
 $key=$cart?'$suborder':'$order';
 $include="\n@include('order31',['shopKey31'=>".$key."->id])\n";
 $s=substr($s,0,$cart?$end:$start).$include.($cart?"@endforeach\n".$actions:'').substr($s,$end+strlen('@endforeach'));
 $s=str_replace('href="/account">Theo dõi đơn hàng','href="/orders">Theo dõi đơn hàng',$s);
 file_put_contents($file,$s);
}
PHP31
php artisan view:cache
for file in storage/framework/views/*.php; do php -l "$file" >/dev/null; done
php artisan view:clear
ORDER31


# Use the catalog artwork inside the existing cart label
RUN <<'CART32'
set -eu
php <<'PHP32'
<?php
$file='resources/views/market.blade.php';
$view=file_get_contents($file);
$label='{{ $variant->name }} · {{ $variant->label }}</label>';
$row=<<<'ROW32'
<span style="display:flex;align-items:center;gap:14px;min-width:0;text-align:left">
@if(isset($variant->cover) && $variant->cover>=0 && $variant->cover<9)
<span role="img" aria-label="Bìa {{ $variant->name }}" style="display:block;flex:none;width:clamp(56px,9vw,80px);aspect-ratio:4/5;border-radius:6px;background:url('/textbooks.png') {{ [71,471,878][$variant->cover%3]/934*100 }}% {{ [21,425,830][intdiv($variant->cover,3)]/854*100 }}% / 391.875% 313.5% no-repeat"></span>
@else
<span aria-hidden="true" style="display:grid;place-items:center;width:56px;height:70px;flex:none;background:#245646;border-radius:6px;font-size:25px">📚</span>
@endif
<span style="min-width:0;overflow-wrap:anywhere"><strong>{{ $variant->name }}</strong> · {{ $variant->label }}<br><span style="font-weight:500">{{ number_format($variant->price,0,',','.') }} ₫</span></span>
</span></label>
ROW32;
$view=str_replace($label,$row,$view,$count);
if($count!==1)throw new Exception('Expected one cart label');
file_put_contents($file,$view);
PHP32
php artisan view:cache
for f in storage/framework/views/*.php; do php -l "$f" >/dev/null; done
php artisan view:clear
CART32


# Keep vendor updates on the orders screen and reject stale submissions
RUN <<'VENDOR33'
set -eu
php <<'PHP33'
<?php
$f='routes/accounts.php';$s=file_get_contents($f);
$a=strpos($s,"Route::post('/vendor/orders/{id}'");
$b=strpos($s,'    if ($next)',$a);
$c=strpos($s,"\n});",$b);
if($a===false||$b===false||$c===false)throw new Exception('Missing order action');
$action=<<<'ACTION'
    $changed = $next && $request->input('expected') === $order->status &&
        DB::table('shop_orders')->where('shop_id',$vendor->shop_id)->where('id',$id)
            ->where('status',$order->status)->update(['status'=>$next]);
    $message = $changed ? "Đã cập nhật đơn #$id." : "Đơn #$id đã thay đổi. Hãy kiểm tra trạng thái mới.";
    if ($request->expectsJson()) return response()->json(['message'=>$message,'changed'=>$changed]);
    return redirect('/orders#order-'.$id)->with('notice',$message);
ACTION;
file_put_contents($f,substr($s,0,$b).$action.substr($s,$c));
$f='resources/views/account.blade.php';$s=file_get_contents($f);
foreach([
'<div class="line"><span>#{{ $order->id }}'=>'<div class="line" id="order-{{ $order->id }}" style="scroll-margin-top:100px"><span>#{{ $order->id }}',
'<p>{{ $orders->count() }} đơn con'=>'<p id="order-total33">{{ $orders->count() }} đơn con',
'action="/vendor/orders/{{ $order->id }}">'=>'data-confirm33 action="/vendor/orders/{{ $order->id }}"><input type="hidden" name="expected" value="{{ $order->status }}">',
'</body>'=>'<script src="/vendor33.js" defer></script></body>'
] as $old=>$new){$s=str_replace($old,$new,$s,$n);if(!$n)throw new Exception('Missing '.$old);}
file_put_contents($f,$s);
PHP33
cat > public/vendor33.js <<'JS33'
(()=>{
let busy=false,timer;
function inform(text){
 let note=document.getElementById('order-note33');
 if(!note){note=document.createElement('div');note.id='order-note33';note.setAttribute('role','status');note.style.cssText='position:fixed;top:16px;left:50%;transform:translateX(-50%);padding:12px 18px;z-index:99999;background:#10354b;color:white;border:1px solid #74e6da;border-radius:14px;max-width:90vw;width:max-content;pointer-events:none';document.body.append(note)}
 note.textContent=text;clearTimeout(timer);timer=setTimeout(()=>note.remove(),4500);
}
document.addEventListener('submit',async event=>{
 const form=event.target;if(!form.matches('form[data-confirm33]'))return;
 event.preventDefault();if(busy)return;
 const row=form.closest('.line'),button=form.querySelector('button');
 busy=true;button.disabled=true;let result;
 try{
  const res=await fetch(form.action,{method:'POST',body:new FormData(form),headers:{Accept:'application/json'},redirect:'error'});
  if(!res.ok)throw Error();result=await res.json();
  const page=await fetch('/orders',{cache:'no-store',redirect:'error'});if(!page.ok)throw Error();
  const doc=new DOMParser().parseFromString(await page.text(),'text/html');
  const fresh=doc.getElementById(row.id);if(!fresh)throw Error();
  const top=row.getBoundingClientRect().top;
  row.replaceWith(fresh);
  const total=doc.getElementById('order-total33');if(total)document.getElementById('order-total33')?.replaceWith(total);
  window.scrollBy({top:fresh.getBoundingClientRect().top-top,behavior:'instant'});
  inform(result.message);
 }catch(err){inform((result?.message||'Chưa xác minh được kết quả.')+' Tải lại trang để kiểm tra trước khi thử lại.');}
 finally{setTimeout(()=>{busy=false;button.disabled=false},650)}
});
})();
JS33
php -l routes/accounts.php
php artisan view:cache
for f in storage/framework/views/*.php; do php -l "$f" >/dev/null; done
php artisan view:clear
VENDOR33


# Private conversation list and account-bound chat windows
RUN <<'INBOX35'
set -eu
php <<'PHP35'
<?php
function swap35(&$s,$a,$b){$s=str_replace($a,$b,$s,$n);if(!$n)throw new Exception('Missing inbox anchor: '.$a);}
$f='routes/social25.php';$s=file_get_contents($f);
swap35($s,'$people=DB::table(\'accounts as a\')', <<<'LIST35'
$directory=$r->boolean('directory') || trim($q)!=='';
 $people=DB::table('accounts as a')->when(!$directory,fn($b)=>$b->whereNotNull('d.last_id'))
LIST35);
swap35($s,"return view('social25',compact('people','me','q')+['mode'=>'list']);", "return response()->view('social25',compact('people','me','q','directory')+['mode'=>'list'])->header('Cache-Control','private, no-store');");
swap35($s,'abort_if($me==$id,403);', <<<'GUARD35'
abort_if($me==$id,403);abort_unless((string)$r->header('X-W03-Account')===(string)$me,409);
GUARD35);
$s.= <<<'CHECK35'

Route::get('/message-session',function(Request $r){
 $a=account($r);
 return response('', $a && (string)$a->id===(string)$r->header('X-W03-Account') ? 204 : 409)->header('Cache-Control','private, no-store');
});
CHECK35;
file_put_contents($f,$s);
$f='resources/views/social25.blade.php';$s=file_get_contents($f);
swap35($s,'<h3>Tin nhắn riêng</h3>', <<<'HEAD35'
<h3>Tin nhắn riêng · Tài khoản #{{ $me }}</h3>
<nav class="row25" style="margin-bottom:14px"><a href="/messages" style="font-weight:{{ $directory?400:750 }}">Hội thoại của tôi</a><a href="/messages?directory=1" style="font-weight:{{ $directory?750:400 }}">Tìm thành viên</a></nav>
HEAD35);
swap35($s,'@forelse($people as $u)', <<<'TABS35'
<p>{{ $directory?'Danh bạ thành viên':'Cuộc trò chuyện gần đây' }}</p>
@forelse($people as $u)
TABS35);
swap35($s,'<p>Chưa tìm thấy thành viên.</p>', '<p>{{ $directory?\'Không tìm thấy thành viên.\':\'Bạn chưa có cuộc trò chuyện nào. Chọn Tìm thành viên để nhắn tin.\' }}</p>');
swap35($s,'Riêng tư · 100 tin gần nhất','Bạn đang dùng tài khoản #{{ $me }} · 100 tin gần nhất');
swap35($s,'src="/dm25.js"','src="/dm25.js?v=35"');
swap35($s,'</main></body>', <<<'FOOT35'

@if(in_array($mode,['list','chat']))
<script src="/session35.js" data-owner="{{ $me }}"></script>
@endif
</main></body>
FOOT35);
file_put_contents($f,$s);
$f='public/dm25.js';$s=file_get_contents($f);
swap35($s,"headers={Accept:'application/json'}","headers={Accept:'application/json','X-W03-Account':log.dataset.me}");
swap35($s,'if(!r.ok)throw Error();', 'if([401,403,409,419].includes(r.status))return reset35();if(!r.ok)throw Error();');
swap35($s,'if(r.status!==204)throw Error();','if([401,403,409,419].includes(r.status))return reset35();if(r.status!==204)throw Error();');
file_put_contents($f,"function reset35(){document.querySelector('main').replaceChildren();location.replace('/messages')}\n".$s);
PHP35
cat > public/session35.js <<'SESSION35'
(()=>{
 const owner=document.currentScript.dataset.owner,area=document.querySelector('main');let seq=0;
 async function check(){
  const n=++seq;
  try{
   const r=await fetch('/message-session',{cache:'no-store',headers:{'X-W03-Account':owner,Accept:'application/json'}});
   if(n!==seq)return;
   if([401,403,409,419].includes(r.status)){area.replaceChildren();location.replace('/messages');return}
   if(r.status===204)area.style.visibility='';else throw Error();
  }catch{if(n===seq && area.style.visibility==='hidden'){area.replaceChildren();location.replace('/messages')}}
 }
 function hide(){seq++;area.style.visibility='hidden'}
 addEventListener('pagehide',hide);addEventListener('pageshow',check);addEventListener('focus',check);
 document.addEventListener('visibilitychange',()=>document.hidden?hide():check());
 setInterval(()=>{if(!document.hidden)check()},12000);
})();
SESSION35
php -l routes/social25.php
php artisan view:cache
for f in storage/framework/views/*.php; do php -l "$f" >/tmp/check35 || { cat /tmp/check35; exit 1; }; done
php artisan view:clear
INBOX35


# Both directions must match both participants, including before LIMIT.
RUN <<'PAIR36'
set -eu
php <<'PHP36'
<?php
$f='routes/social25.php';$s=file_get_contents($f);
$old=<<<'OLD36'
->where(fn($x)=>$x->where(['sender'=>$me,'recipient'=>$id])->orWhere(['sender'=>$id,'recipient'=>$me]))
OLD36;
$new=<<<'NEW36'
->whereRaw('((sender = ? AND recipient = ?) OR (sender = ? AND recipient = ?))',[$me,$id,$id,$me])
NEW36;
$s=str_replace($old,$new,$s,$count);if($count!==1) throw new Exception('DM filter not replaced');
file_put_contents($f,$s);
PHP36
php -l routes/social25.php
PAIR36


# Bind the floating messenger to the account that rendered its parent.
RUN <<'WINDOW37'
set -eu
php <<'FIX37'
<?php
function fix37($file,$pairs){$s=file_get_contents($file);foreach($pairs as $a=>$b){$s=str_replace($a,$b,$s,$n);if(!$n)throw new Exception('Missing: '.$a);}file_put_contents($file,$s);}
fix37('resources/views/hldock.blade.php',[
'id="hlDock"'=>'id="hlDock" data-owner="{{ account(request())?->id ?? 0 }}"',
'/hl-dock.js'=>'/hl-dock.js?v=37']);
fix37('public/hl-dock.js',[
"id('hlOpen').href='/'+key;"=>"const target='/'+key+(key==='messages'?'?owner='+id('hlDock').dataset.owner:'');id('hlOpen').href=target;",
"f.src='/'+key;"=>'f.src=target;']);
fix37('routes/social25.php',[
'->withQueryString();'=>"->withQueryString()->appends(['owner'=>\$me]);",
"if(!account(\$r))return view('social25',['mode'=>'guest']);"=><<<'OWNER37'
if($r->has('owner') && $r->integer('owner')!==(int)(account($r)?->id??0))return response('<meta charset="utf-8"><p style="background:white;color:#123;padding:15px;font:16px system-ui">Tài khoản đã thay đổi. <a href="/account" target="_top">Mở lại trang tài khoản</a></p>',409)->header('Cache-Control','private, no-store');
if(!account($r))return view('social25',['mode'=>'guest']);
OWNER37
]);
fix37('app/Http/Middleware/Epoch25.php',['return $out;'=> <<<'NOSTORE37'
if($r->isMethod('get') && ($a || $r->is('messages*','account','member/*'))){$out->headers->set('Cache-Control','private, no-store, max-age=0');}
 return $out;
NOSTORE37
]);
fix37('resources/views/social25.blade.php',[
'href="/messages?to={{ $u->id }}"'=>'href="/messages?owner={{ $me }}&amp;to={{ $u->id }}"',
'href="/messages?directory=1"'=>'href="/messages?owner={{ $me }}&amp;directory=1"',
'href="/messages"'=>'href="/messages?owner={{ $me }}"',
'action="/messages"><input'=>'action="/messages"><input type="hidden" name="owner" value="{{ $me }}"><input',
'<script src="/dm25.js?v=35"></script>'=>'',
'<script src="/session35.js" data-owner="{{ $me }}"></script>'=>'<script src="/session37.js" data-owner="{{ $me }}"></script>',
'<main class="space25"'=>'<main class="space25" @if(in_array($mode,[\'list\',\'chat\'])) style="visibility:hidden" @endif']);
fix37('public/dm25.js',[
"function reset35(){document.querySelector('main').replaceChildren();location.replace('/messages')}"=>'function reset35(){window.lock37()}',
'if(n!==seq)return;'=>'if(n!==seq||!log.isConnected)return;',
'if(!document.hidden)load()'=>'if(!document.hidden&&log.isConnected)load()',
'if(btn.disabled)return;'=>'if(btn.disabled||!f.isConnected)return;']);
FIX37
cat > public/session37.js <<'SCRIPT37'
(()=>{
 const owner=document.currentScript.dataset.owner,area=document.querySelector('main');let seq=0,locked=false,started=false;
 function matches(){try{return self===top||parent.document.getElementById('hlDock')?.dataset.owner===owner}catch{return false}}
 window.lock37=()=>{
  locked=true;seq++;const link=document.createElement('a');link.href='/account';link.target='_top';link.textContent='Mở lại trang tài khoản';area.replaceChildren('Phiên đã thay đổi hoặc không xác minh được tài khoản. ',link);area.style.visibility='visible';
 };
 function hide(){if(!locked){seq++;area.style.visibility='hidden'}}
 async function check(){
  if(locked||document.hidden)return;
  if(!matches())return window.lock37();
  const n=++seq;
  try{
   const r=await fetch('/message-session',{cache:'no-store',redirect:'error',headers:{'X-W03-Account':owner,Accept:'application/json'}});
   if(n!==seq)return;
   if(r.status!==204||!matches())return window.lock37();
   area.style.visibility='visible';
   if(!started&&document.getElementById('send25')){started=true;const js=document.createElement('script');js.src='/dm25.js?v=37';document.body.append(js)}
  }catch{if(n===seq)window.lock37()}
 }
 addEventListener('pagehide',hide);addEventListener('pageshow',check);addEventListener('focus',check);
 document.addEventListener('visibilitychange',()=>document.hidden?hide():check());setInterval(check,12000);check();
})();
SCRIPT37
php -l routes/social25.php
php -l app/Http/Middleware/Epoch25.php
php artisan view:cache
for f in storage/framework/views/*.php; do php -l "$f" >/tmp/check37 || { cat /tmp/check37; exit 1; }; done
php artisan view:clear
WINDOW37


# Public usernames, independent of private email addresses and numeric keys
RUN <<'NAMES38'
set -eu
cat > database/migrations/2026_12_15_000038_usernames.php <<'MIG38'
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\{Schema,DB};
return new class extends Migration {
 public function up():void{
  if(!Schema::hasColumn('accounts','username'))Schema::table('accounts',fn($t)=>$t->string('username',30)->nullable()->unique());
  DB::table('accounts')->whereNull('username')->orderBy('id')->chunkById(100,function($users){
   foreach($users as $u){
    $prefix=match($u->role){'teacher'=>'giangvien','vendor'=>'cuahang','admin'=>'quantri',default=>'banhoc'};
    do{$name=$prefix.'_'.bin2hex(random_bytes(4));}while(DB::table('accounts')->where('username',$name)->exists());
    DB::table('accounts')->where('id',$u->id)->whereNull('username')->update(['username'=>$name]);
   }
  });
 }
 public function down():void{Schema::table('accounts',fn($t)=>$t->dropColumn('username'));}
};
MIG38
php <<'PHP38'
<?php
function replace38($f,$pairs){$s=file_get_contents($f);foreach($pairs as $a=>$b){$s=str_replace($a,$b,$s,$n);if(!$n)throw new Exception('Missing username anchor: '.$a);}file_put_contents($f,$s);}
$r='routes/accounts.php';
file_put_contents($r,<<<'HELP38'

function username38($request,$except=null){
 $name=$request->input('username');
 if(!is_string($name)||!preg_match('/^[A-Za-z0-9_]{3,30}$/D',trim($name)))throw ValidationException::withMessages(['username'=>'Tên đăng nhập cần 3–30 ký tự, chỉ dùng chữ không dấu, số hoặc dấu gạch dưới.']);
 $name=strtolower(trim($name));
 if(DB::table('accounts')->where('username',$name)->when($except,fn($q)=>$q->where('id','!=',$except))->exists())throw ValidationException::withMessages(['username'=>'Tên đăng nhập này đã được sử dụng.']);
 return $name;
}
function name38($id){static $names=[];return $names[$id]??=DB::table('accounts')->where('id',$id)->value('username')??'banhoc';}
HELP38,FILE_APPEND);
replace38($r,[
'$id=DB::transaction(function()use($data){'=>'$data[\'username\']=username38($request);' . "\n    " . '$id=DB::transaction(function()use($data){',
"DB::table('accounts')->insertGetId(['shop_id'=>\$shop,"=>"DB::table('accounts')->insertGetId(['shop_id'=>\$shop,'username'=>\$data['username'],",
"'email'=>'required|email','password'=>'required|string|max:72'"=>"'email'=>'required|string|max:190','password'=>'required|string|max:72'",
"->where('email', \$data['email'])->where('active', true)"=> <<<'LOGIN38'
->where(str_contains($data['email'],'@')?'email':'username',str_contains($data['email'],'@')?$data['email']:strtolower($data['email']))->where('active', true)
LOGIN38,
'Email hoặc mật khẩu không hợp lệ.'=>'Tên đăng nhập, email hoặc mật khẩu không hợp lệ.'
]);
replace38('resources/views/account.blade.php',[
'<label>Email <input name="email" type="email" required></label>'=> <<<'FORM38'
@if($route==='register')
<label>Tên đăng nhập<input type="text" name="username" autocomplete="username" minlength="3" maxlength="30" pattern="[A-Za-z0-9_]{3,30}" value="{{ old('username') }}" placeholder="Ví dụ camthanh_22" required><small>3–30 ký tự gồm chữ không dấu, số hoặc dấu gạch dưới. Tên này hiển thị công khai.</small></label>
<label>Email<input name="email" type="email" autocomplete="email" required></label>
@else
<label>Tên đăng nhập hoặc email<input name="email" type="text" autocomplete="username" required maxlength="190"></label>
@endif
FORM38
]);
replace38('routes/social25.php',[
"unset(\$d['photo']);"=>"\$newName=\$r->has('username')?username38(\$r,\$id):null; unset(\$d['photo']);",
"DB::table('cards25')->updateOrInsert(['id'=>\$id],\$d);"=> <<<'SAVE38'
DB::transaction(function()use($newName,$id,$d){
 if($newName!==null)DB::table('accounts')->where('id',$id)->update(['username'=>$newName]);
 DB::table('cards25')->updateOrInsert(['id'=>$id],$d);
});
SAVE38,
"->orWhere('a.id',(int)ltrim(\$q,'#'))"=>"->orWhere('a.username','like','%'.str_replace('_','\\\\_',ltrim(\$q,'@')).'%')",
"['a.id','c.nickname','c.photo','d.last_id']"=>"['a.id','a.username','c.nickname','c.photo','d.last_id']"
]);
replace38('resources/views/card25.blade.php',[
"\$card->nickname??'HL'"=>'$card->nickname??name38($id)',
"{{ \$card->nickname??'Thành viên' }} <small>#{{ \$id }}</small>"=>"{{ \$card->nickname??name38(\$id) }} @if(!empty(\$card->nickname) && \$card->nickname!==name38(\$id))<small>{{ '@'.name38(\$id) }}</small>@endif",
'<label>Tên hiển thị<input name="nickname" placeholder="Thành viên"'=> <<<'EDIT38'
<label>Tên đăng nhập<input name="username" value="{{ old('username',name38($id)) }}" minlength="3" maxlength="30" pattern="[A-Za-z0-9_]{3,30}" required><small>Tên công khai, dùng chữ không dấu, số hoặc dấu gạch dưới.</small></label>
<label>Tên hiển thị<input name="nickname"
EDIT38
]);
replace38('resources/views/social25.blade.php',[
'Tin nhắn riêng · Tài khoản #{{ $me }}'=>'Tin nhắn riêng',
'Bạn đang dùng tài khoản #{{ $me }} · 100 tin gần nhất'=>'100 tin gần nhất',
'Tên hiển thị hoặc mã số'=>'Tên hiển thị hoặc tên đăng nhập',
"\$u->nickname??'HL'"=>'$u->nickname??$u->username',
"{{ \$u->nickname??'Thành viên' }} #{{ \$u->id }}"=>"{{ \$u->nickname??\$u->username }} @if(!empty(\$u->nickname) && \$u->nickname!==\$u->username)<small>{{ '@'.\$u->username }}</small>@endif",
"{{ \$card->nickname??'Thành viên' }} #{{ \$id }}"=>"{{ \$card->nickname??name38(\$id) }}"
]);
PHP38
php -l database/migrations/2026_12_15_000038_usernames.php
php -l routes/accounts.php
php -l routes/social25.php
php artisan view:cache
for f in storage/framework/views/*.php; do php -l "$f" >/tmp/check38 || { cat /tmp/check38; exit 1; }; done
php artisan view:clear
NAMES38


# Self-service account removal. Keep anonymous foreign keys for shared records.
RUN <<'REMOVE39'
set -eu
php <<'EDIT39'
<?php
$f='resources/views/card25.blade.php';$s=file_get_contents($f);
$anchor='<button type="button" data-popup="key26">';
$s=str_replace($anchor,'<a href="/account/delete" target="_top" style="color:var(--ink);border-left:3px solid #e15b65">Xóa tài khoản</a>'.$anchor,$s,$n);
if(!$n)throw new Exception('Missing account menu');file_put_contents($f,$s);
$f='routes/accounts.php';$s=file_get_contents($f);
$s=str_replace("->where('role', '<>', 'admin')","->whereNotIn('role',['admin','deleted'])",$s,$n);
if($n<2)throw new Exception('Missing admin guards');file_put_contents($f,$s);
EDIT39
cat >> routes/accounts.php <<'ROUTE39'

Route::get('/account/delete',function(Request $request){
 $user=account($request);if(!$user)return redirect('/account');
 return response()->view('delete39',compact('user'))->header('Cache-Control','private, no-store');
});
Route::post('/account/delete',function(Request $request){
 $user=account($request);abort_unless($user,403);
 $request->validate(['password'=>'required|string|max:72','confirm'=>'accepted','owner'=>'required|integer'],['confirm.accepted'=>'Hãy xác nhận bạn hiểu thao tác này không thể hoàn tác.','password.required'=>'Nhập mật khẩu hiện tại.']);
 abort_unless($request->integer('owner')===$user->id,409);
 $fail=fn($message)=>throw ValidationException::withMessages(['delete'=>$message]);
 if(!Hash::check($request->password,$user->password))$fail('Mật khẩu không đúng. Tài khoản vẫn được giữ nguyên.');
 DB::transaction(function()use($user,$fail){
  $id=$user->id;
  if($user->role==='admin' && DB::table('accounts')->where('role','admin')->where('active',1)->orderBy('id')->lockForUpdate()->get(['id'])->count()<2)$fail('Cần có quản trị viên khác đang hoạt động trước khi xóa tài khoản này.');
  $a=DB::table('accounts')->where('active',1)->lockForUpdate()->find($id);
  abort_unless($a && $a->password===$user->password && $a->role===$user->role,409);
  $myPosts=DB::table('exchange_posts')->where('account_id',$id)->pluck('id');
  $deals=DB::table('exchange_deals')->where(fn($q)=>$q->where('buyer',$id)->orWhereIn('post_id',$myPosts));
  if((clone $deals)->where('state','accepted')->exists())$fail('Hãy hoàn tất hoặc hủy giao dịch trao đổi đã nhận trước khi xóa tài khoản.');
  if($a->role==='vendor' && $a->shop_id && !DB::table('accounts')->where('shop_id',$a->shop_id)->where('role','vendor')->where('active',1)->where('id','<>',$id)->exists()){
   if(DB::table('shop_orders')->where('shop_id',$a->shop_id)->whereNotIn('status',['delivered','cancelled'])->exists())$fail('Gian hàng còn đơn chưa kết thúc. Hãy xử lý đơn hoặc bàn giao gian hàng trước.');
   DB::table('products')->where('shop_id',$a->shop_id)->update(['visible'=>false]);
  }
  if($a->role==='teacher' && DB::table('lessons')->where('account_id',$id)->where('starts_at','>',now()->subHour())->exists())$fail('Hãy hoàn tất hoặc bàn giao các buổi dạy sắp tới trước khi xóa tài khoản.');
  $deals->where('state','waiting')->update(['state'=>'cancelled']);
  DB::table('exchange_posts')->where('account_id',$id)->update(['closed'=>true]);
  DB::table('lesson_bookings')->where('account_id',$id)->whereIn('lesson_id',DB::table('lessons')->select('id')->where('starts_at','>',now()))->delete();
  DB::table('favorites')->where('account_id',$id)->delete();
  DB::table('cards25')->where('id',$id)->delete();
  DB::table('orders')->where('account_id',$id)->whereNotIn('id',DB::table('shop_orders')->select('order_id')->whereNotIn('status',['delivered','cancelled']))->update(['delivery'=>null]);
  DB::table('accounts')->where('id',$id)->update(['active'=>false,'role'=>'deleted','email'=>'removed-'.bin2hex(random_bytes(16)).'@example.invalid','username'=>null,'password'=>'!','shop_id'=>null]);
 },3);
 $request->session()->invalidate();$request->session()->regenerateToken();
 return redirect('/account')->with('notice','Đã xóa tài khoản. Bạn đã được đăng xuất.');
})->middleware('throttle:5,1');
ROUTE39
cat > resources/views/delete39.blade.php <<'VIEW39'
<!doctype html><html lang="vi"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Xóa tài khoản · Học Liệu</title><script src="/theme.js"></script><link rel="stylesheet" href="/style.css"><style>.remove39{width:min(92%,590px);margin:6vh auto;line-height:1.55;overflow-wrap:anywhere}.remove39 form{display:grid;gap:18px}.remove39 input[type=password]{display:block;width:100%;margin-top:6px}.remove39 .check39{display:flex;align-items:flex-start;gap:10px}.remove39 input[type=checkbox]{width:20px;height:20px;min-height:0;flex:none;margin-top:3px}.remove39 footer{display:flex;align-items:center;justify-content:space-between;flex-wrap:wrap;gap:16px}.remove39 button{background:#b52238;color:white}.remove39 [role=alert]{padding:12px;border-left:4px solid #de4255;background:#e349511a}</style></head>
<body><main class="remove39"><a href="/account">← Trang cá nhân</a><section class="panel" style="margin-top:18px"><h1>Xóa tài khoản</h1><p>Bạn sắp xóa vĩnh viễn tài khoản <strong>{{ $user->username }}</strong>. Bạn sẽ mất quyền truy cập trên mọi thiết bị.</p>
@if($errors->any())<p role="alert">{{ $errors->first() }}</p>@endif
<ul><li>Email đăng nhập, tên đăng nhập, mật khẩu, hồ sơ, mã khôi phục và mục yêu thích sẽ bị xóa.</li><li>Chỗ học sắp tới và đề nghị đang chờ sẽ bị hủy. Tin trao đổi sẽ đóng.</li><li>Hệ thống giữ bản ghi ẩn danh, lịch sử đơn, nội dung đã chia sẻ và tin nhắn. Thông tin đã ghi trong nội dung hoặc đơn đang xử lý có thể vẫn còn.</li></ul>
@if($user->role==='vendor')<p>Nếu bạn là người bán cuối cùng của gian hàng, sản phẩm sẽ bị ẩn. Hãy xử lý hết đơn hoặc bàn giao trước.</p>@endif
@if($user->role==='admin')<p>Không thể xóa quản trị viên hoạt động cuối cùng.</p>@endif
<form method="post" action="/account/delete">@csrf
<input type="hidden" name="owner" value="{{ $user->id }}"><label>Mật khẩu hiện tại<input type="password" name="password" autocomplete="current-password" required maxlength="72"></label>
<label class="check39"><input type="checkbox" name="confirm" value="1" required>Tôi hiểu rằng không thể khôi phục tài khoản sau khi xóa.</label>
<footer><a href="/account">Hủy và quay lại</a><button type="submit">Xóa vĩnh viễn</button></footer></form></section></main></body></html>
VIEW39
php -l routes/accounts.php
php artisan view:cache
for f in storage/framework/views/*.php; do php -l "$f" >/tmp/check39 || { cat /tmp/check39; exit 1; }; done
php artisan view:clear
REMOVE39


# Separate read state per account, section and conversation
RUN <<'BADGES40'
set -eu
cat > app/Seen40.php <<'LIB40'
<?php
namespace App;
use Illuminate\Support\Facades\DB;
class Seen40 {
 static function stamp($rows,$reply=0){return hash('sha256',json_encode([$rows->pluck('status','id')->sortKeys()->all(),(int)$reply]));}
 static function state($a){
  $q=DB::table('shop_orders as s')->join('orders as o','o.id','=','s.order_id')->orderByDesc('s.id');
  $own=(clone $q)->where('o.account_id',$a->id)->limit(40)->get(['s.id','s.status']);
  $orders=match($a->role){'vendor'=>$q->where('s.shop_id',$a->shop_id),'admin'=>$q,default=>$q->where('o.account_id',$a->id)};
  $reply=DB::table('discussion_replies as r')->join('discussions as d','d.id','=','r.discussion_id')->where('d.account_id',$a->id)->where('r.account_id','<>',$a->id)->max('r.id');
  $in=DB::table('dm25')->where('recipient',$a->id)->groupBy('sender')->selectRaw('sender,MAX(id) as last_msg')->pluck('last_msg','sender');
  return ['orders'=>self::stamp($orders->get(['s.id','s.status'])),'notifications'=>self::stamp($own,$reply),'messages'=>$in->all()];
 }
}
LIB40
cat > database/migrations/2026_12_15_000040_seen.php <<'MIG40'
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\{Schema,DB};
return new class extends Migration {
 public function up():void{
  if(!Schema::hasTable('seen40'))Schema::create('seen40',function($t){$t->unsignedBigInteger('owner')->primary();$t->text('state');});
  DB::table('accounts')->where('active',1)->chunkById(100,function($users){foreach($users as $a)DB::table('seen40')->insertOrIgnore(['owner'=>$a->id,'state'=>json_encode(\App\Seen40::state($a))]);});
 }
 public function down():void{Schema::dropIfExists('seen40');}
};
MIG40
cat >> routes/accounts.php <<'API40'

Route::match(['GET','POST'],'/unread',function(Request $request){
 $a=account($request);abort_unless($a && (string)$a->id===(string)$request->header('X-W03-Account'),403);
 $read=fn()=>json_decode(DB::table('seen40')->where('owner',$a->id)->value('state')??'{}',true);
 if($request->isMethod('post')){
  $request->validate(['section'=>'required|in:orders,notifications,messages']);
  DB::transaction(function()use($request,$a,$read){
   abort_unless(DB::table('accounts')->where('active',1)->lockForUpdate()->find($a->id),403);
   $seen=$read();$key=$request->input('section');
   if($key==='messages'){
    $m=DB::table('dm25')->where('recipient',$a->id)->find($request->integer('last'),['id','sender']);abort_unless($m,422);
    $seen['messages'][$m->sender]=max($m->id,$seen['messages'][$m->sender]??0);
   }else{
    $stamp=\App\Seen40::state($a)[$key];if($stamp!==$request->input('stamp'))return;
    $seen[$key]=$stamp;
   }
   DB::table('seen40')->updateOrInsert(['owner'=>$a->id],['state'=>json_encode($seen)]);
  });
 }
 $seen=$read();$now=\App\Seen40::state($a);$empty=\App\Seen40::stamp(collect());
 return response()->json(['orders'=>($seen['orders']??$empty)!==$now['orders'],'notifications'=>($seen['notifications']??$empty)!==$now['notifications'],'messages'=>array_keys(array_filter($now['messages'],fn($id,$peer)=>$id>($seen['messages'][$peer]??0),ARRAY_FILTER_USE_BOTH))])->header('Cache-Control','private, no-store');
});
API40
cat > resources/views/badges40.blade.php <<'UI40'
@if(account(request()))
<style>
.w40mark{position:relative!important;overflow:visible!important}.w40dot{position:absolute!important;display:block!important;box-sizing:content-box!important;top:0;right:-5px;width:8px!important;height:8px!important;min-width:0!important;padding:0!important;border-radius:50%!important;background:#f53850!important;box-shadow:0 0 0 2px var(--surface,#fff);pointer-events:none;z-index:4}.hlRail .w40dot{top:2px;right:2px}.person25 .w40dot,.rail9 .w40dot,#list26 .w40dot{top:calc(50% - 4px);right:8px}
</style>
<script src="/badges40.js" defer data-owner="{{ account(request())->id }}" data-csrf="{{ csrf_token() }}"></script>
@endif
UI40
cat > public/badges40.js <<'JS40'
(()=>{
 const {owner,csrf}=document.currentScript.dataset;
 const hdr={'X-W03-Account':owner,Accept:'application/json','X-CSRF-TOKEN':csrf};
 let seq=0,acked=0,busy=false,prev=0;
 function visible(){return !document.hidden && (self===top|| (frameElement?.getClientRects().length>0 && parent.document.querySelector('#hlDock')?.dataset.owner===owner))}
 function mark(el,show){let d=el.querySelector('.w40dot');if(!show){d?.remove();el.classList.remove('w40mark');return}if(d)return;el.classList.add('w40mark');d=document.createElement('i');d.className='w40dot';d.setAttribute('role','img');d.setAttribute('aria-label','Có cập nhật mới');el.append(d)}
 function draw(data){for(const [selector,on] of [['a[href="/notifications"]',data.notifications],['a[href="/orders"]:not(.hlUpdate)',data.orders],['[data-chat="messages"],a[href="/messages"]',data.messages.length]])document.querySelectorAll(selector).forEach(el=>mark(el,on));
 document.querySelectorAll('a.person25').forEach(el=>mark(el,data.messages.map(String).includes(new URL(el.href).searchParams.get('to'))));}
 async function sync(body){if(!visible())return false;let n=++seq;try{let r=await fetch('/unread',{headers:hdr,method:body?'POST':'GET',body:body?new URLSearchParams(body):undefined,cache:'no-store',redirect:'error'});if(!r.ok){if(r.status===403)draw({messages:[]});return false}let data=await r.json();if(n===seq)draw(data);if(body&&self!==top)parent.postMessage('read40',location.origin);return true}catch{return false}}
 function chat(){let log=document.querySelector('#log25');if(!log||!visible()||busy||!log.isConnected||!log.getClientRects().length||getComputedStyle(log).visibility!=='visible'||log.scrollHeight-log.scrollTop-log.clientHeight>24)return;let last=Number(log.dataset.latest);if(!last||acked>=last)return;busy=true;sync({section:'messages',last}).then(ok=>{if(ok)acked=last;busy=false})}
 function section(){if(!visible())return;let meta=document.querySelector('[data-read40]');if(meta&&prev!==meta.dataset.stamp){const stamp=meta.dataset.stamp;sync({section:meta.dataset.read40,stamp}).then(ok=>{if(ok)prev=stamp})}else sync()}
 const log=document.querySelector('#log25');if(log){log.addEventListener('scroll',chat);setInterval(chat,1500);addEventListener('incoming40',chat)}else{section();setInterval(()=>sync(),12000);document.addEventListener('visibilitychange',section);addEventListener('message',e=>{if(e.origin===location.origin&&e.data==='read40')sync()});addEventListener('orders40',section);if(self===top)document.querySelector('[data-chat="messages"]')?.addEventListener('click',()=>document.getElementById('frame-messages')?.contentWindow?.postMessage('check40',location.origin));addEventListener('message',e=>{if(e.origin===location.origin&&e.data==='check40')sync()})}
})();
JS40
php <<'WIRE40'
<?php
function put40($file,$from,$to){$s=str_replace($from,$to,file_get_contents($file),$n);if(!$n)throw new Exception('Missing '.$from);file_put_contents($file,$s);}
$d='resources/views/';
file_put_contents($d.'hldock.blade.php',"\n@include('badges40')\n",FILE_APPEND);
put40($d.'social25.blade.php','<script src="/session37.js"',"@include('badges40')\n<script src=\"/session37.js\"");
put40($d.'account.blade.php','<p id="order-total33">','<p id="order-total33" data-read40="orders" data-stamp="{{ \\App\\Seen40::stamp($orders) }}">');
put40($d.'hlinbox.blade.php','<h2>Trạng thái đơn hàng</h2>','<h2 data-read40="notifications" data-stamp="{{ \\App\\Seen40::stamp($updates,$responses->max(\'id\')) }}">Trạng thái đơn hàng</h2>');
put40('public/vendor33.js','inform(result.message);',"window.dispatchEvent(new Event('orders40'));inform(result.message);");
put40($d.'account.blade.php','/vendor33.js','/vendor33.js?v=40');
put40('public/session37.js','/dm25.js?v=37','/dm25.js?v=40');
put40($d.'social25.blade.php','/session37.js','/session37.js?v=40');
put40('public/dm25.js','if(scroll)log.scrollTop=log.scrollHeight',"if(scroll)log.scrollTop=log.scrollHeight;log.dataset.latest=a.filter(m=>m.sender!=log.dataset.me).at(-1)?.id||0;window.dispatchEvent(new Event('incoming40'))");
put40('routes/accounts.php',"DB::table('cards25')->where('id',\$id)->delete();","DB::table('seen40')->where('owner',\$id)->delete();DB::table('cards25')->where('id',\$id)->delete();");
WIRE40
php -l app/Seen40.php
php -l routes/accounts.php
php -l database/migrations/2026_12_15_000040_seen.php
php artisan view:cache
for f in storage/framework/views/*.php; do php -l "$f" >/tmp/check40 || { cat /tmp/check40; exit 1; }; done
php artisan view:clear
BADGES40


# Classroom conversation badges and member names
RUN <<'ROOM41'
set -eu
cat >> routes/accounts.php <<'HELP41'

function names41($ids){
 return DB::table('accounts as a')->leftJoin('cards25 as c','c.id','=','a.id')->whereIn('a.id',$ids)->get(['a.id','a.username','c.nickname'])->mapWithKeys(fn($a)=>[$a->id=>$a->nickname?:($a->username?:'Người dùng đã xóa')]);
}
function unread41($a,$seen){
 $rooms=DB::table('lessons')->where(function($q)use($a){
  $q->whereIn('id',DB::table('lesson_bookings')->where('account_id',$a->id)->select('lesson_id'));
  if($a->role==='teacher')$q->orWhere('account_id',$a->id);
 })->get(['id','title','account_id'])->keyBy('id');
 if($rooms->isEmpty())return [];
 $rows=DB::table('class_lines')->whereIn('lesson_id',$rooms->keys())->where('sender','<>',$a->id)->where(fn($q)=>$q->whereNull('recipient')->orWhere('recipient',$a->id))->selectRaw('lesson_id, CASE WHEN recipient IS NULL THEN 0 ELSE sender END as contact41, MAX(id) as newest')->groupBy('lesson_id','contact41')->orderByDesc('newest')->get();
 $labels=names41($rows->pluck('contact41')->unique());$out=[];
 foreach($rows as $r){
  $id=(int)$r->lesson_id;$peer=(int)$r->contact41;
  if($r->newest<=($seen['rooms'][$id.':'.$peer]??0))continue;
  if($peer && $peer!=$rooms[$id]->account_id && !DB::table('lesson_bookings')->where('lesson_id',$id)->where('account_id',$peer)->exists())continue;
  $out[]=['room'=>$id,'peer'=>$peer,'title'=>($peer?($labels[$peer]??'Thành viên').' · ':'').$rooms[$id]->title];
 }
 return $out;
}
HELP41
php <<'PHP41'
<?php
function edit41($file,$pairs){$s=file_get_contents($file);foreach($pairs as $old=>$new){$s=str_replace($old,$new,$s,$n);if(!$n)throw new Exception('Missing '.$old);}file_put_contents($file,$s);}
edit41('routes/accounts.php',[
'in:orders,notifications,messages'=>'in:orders,notifications,messages,rooms',
"if(\$key==='messages'){"=> <<<'SEEN41'
if($key==='rooms'){
    $room=$request->integer('room');$data=room19($request,$room);$peer=$data['peer'];
    $q=DB::table('class_lines')->where('lesson_id',$room)->where('sender','<>',$a->id);
    if($peer)$q->where('sender',$peer)->where('recipient',$a->id);else $q->whereNull('recipient');
    $m=$q->find($request->integer('last'),['id']);abort_unless($m,422);
    $k=$room.':'.$peer;$seen['rooms'][$k]=max($m->id,$seen['rooms'][$k]??0);
   }elseif($key==='messages'){
SEEN41,
"['orders'=>(\$seen"=>"['rooms'=>unread41(\$a,\$seen),'orders'=>(\$seen"
]);
edit41('routes/rooms19.php',[
'$data=room19($r,$id);$me='=>' $data=room19($r,$id);abort_unless((string)$r->header(\'X-W03-Account\')===(string)$data[\'account\']->id,409);$me=',
'$data=room19($r,$id);$d=$r->validate'=>'$data=room19($r,$id);abort_unless((string)$r->header(\'X-W03-Account\')===(string)$data[\'account\']->id,409);$d=$r->validate',
"return response()->json(compact('lines','contacts'))"=> <<<'NAMES41'
$names=names41($lines->pluck('sender')->unique());foreach($lines as $line)$line->name=$names[$line->sender]??'Người dùng đã xóa';
 return response()->json(compact('lines','contacts'))
NAMES41
]);
edit41('resources/views/class19.blade.php',[
'@foreach($members as $member)'=>"@php(\$names41=names41(\$members))\n@foreach(\$members as \$member)",
'Bạn · #{{ $member }}'=>'{{ $names41[$member] }} (Bạn)',
"{{ \$member==\$lesson->account_id?'Giảng viên':'Học viên' }} #{{ \$member }}"=>"{{ \$names41[\$member] }}{{ \$member==\$lesson->account_id?' · Giảng viên':'' }}",
"(\$peer==\$lesson->account_id?'Giảng viên':'Học viên').' #'.\$peer"=>'$names41[$peer]',
'/room19.js?v=20'=>'/room19.js?v=41'
]);
edit41('public/room19.js',[
"headers:{Accept:'application/json'}"=>"headers:{Accept:'application/json','X-W03-Account':t.dataset.me}",
"m.sender==t.dataset.teacher?'Giảng viên':'Học viên #'+m.sender"=>"m.name+(m.sender==t.dataset.teacher?' · Giảng viên':'')",
'if(go)log.scrollTop=log.scrollHeight;'=>"if(go)log.scrollTop=log.scrollHeight;log.dataset.incoming=data.lines.filter(m=>m.sender!=t.dataset.me).at(-1)?.id||0;window.dispatchEvent(new Event('class41'));",
'if(!r.ok)throw Error();'=>"if([403,409,401].includes(r.status)){log.replaceChildren();b.disabled=true;throw Error()}if(!r.ok)throw Error();"
]);
edit41('resources/views/social25.blade.php',['<h3>Tin nhắn riêng</h3>'=>'<h3>Tin nhắn riêng</h3><div id="rooms41" aria-live="polite"></div>']);
edit41('resources/views/badges40.blade.php',['/badges40.js'=>'/badges40.js?v=41','</style>'=>'.people19 .w40dot,.room23 .w40dot{right:7px;top:calc(50% - 4px)}#rooms41 a{display:block;position:relative;padding:10px 22px 10px 12px;background:var(--wash,#289dab18);margin-bottom:8px;border-radius:12px;overflow-wrap:anywhere}#rooms41 a:after{content:"";position:absolute;right:9px;top:45%;width:8px;height:8px;border-radius:50%;background:#f53850}</style>']);
edit41('public/badges40.js',[
'function draw(data){for'=> <<<'DRAW41'
function draw(data){
 const rooms=data.rooms||[];
 document.querySelectorAll('a[href="/study"],a[href="/study#lop"]').forEach(el=>mark(el,rooms.length));
 document.querySelectorAll('a.room23,.people19 a[href^="/class/"]').forEach(el=>{const u=new URL(el.href);mark(el,rooms.some(x=>x.room===Number(u.pathname.split('/')[2])&&(el.classList.contains('room23')||x.peer===Number(u.searchParams.get('peer')))))});
 const holder=document.getElementById('rooms41');if(holder&&holder.dataset.items!==JSON.stringify(rooms)){
  holder.dataset.items=JSON.stringify(rooms);holder.replaceChildren();for(const x of rooms){const link=document.createElement('a');link.target='_top';link.href='/class/'+x.room+(x.peer?'?peer='+x.peer:'')+'#talk19';link.textContent=(x.peer?'Tin riêng trong lớp · ':'Nhóm lớp · ')+x.title;holder.append(link)}
 }
 for
DRAW41,
'data.messages.length]]'=>'data.messages.length||rooms.length]]',
'const log=document.querySelector(\'#log25\');if(log){'=> <<<'READ41'
const lines=document.getElementById('lines19');if(lines){
 const room=location.pathname.split('/')[2],peer=new URL(location.href).searchParams.get('peer')||'0';let done=0,sending=false;
 async function readRoom(){const last=Number(lines.dataset.incoming);if(!visible()||sending||!last||last<=done||lines.scrollHeight-lines.clientHeight-lines.scrollTop>28)return;
 const box=lines.getBoundingClientRect();if(box.bottom<50||box.bottom>innerHeight+15||box.top>=innerHeight)return;
 sending=true;if(await sync({section:'rooms',room,peer,last}))done=last;sending=false}
 addEventListener('class41',readRoom);lines.addEventListener('scroll',readRoom);setInterval(readRoom,1500);
}
const log=document.querySelector('#log25');if(log){
READ41
]);
PHP41
php -l routes/rooms19.php
php -l routes/accounts.php
php artisan view:cache
for f in storage/framework/views/*.php; do php -l "$f" >/tmp/check41 || { cat /tmp/check41; exit 1; }; done
php artisan view:clear
ROOM41


# Use the same profile identity for discussion authors and replies.
RUN <<'FEED42'
set -eu
cat >> routes/social25.php <<'API42'

function authors42($ids){
 return DB::table('accounts as a')->leftJoin('cards25 as c','a.id','=','c.id')->whereIn('a.id',collect($ids)->filter()->unique()->values())->where('a.active',true)->select(['a.id','a.username','c.nickname'])->selectRaw('CASE WHEN c.photo IS NULL THEN 0 ELSE 1 END as has_photo')->get()->keyBy('id');
}
function label42($authors,$id){
 $u=$authors->get($id);return !$id?'Ẩn danh':($u?->nickname?:($u?->username?:'Tài khoản không hoạt động'));
}
Route::get('/author-photo/{id}',function(Request $r,int $id){
 member25($r);
 $photo=DB::table('accounts as a')->join('cards25 as c','c.id','=','a.id')->where('a.active',1)->where('a.id',$id)->value('c.photo');
 abort_unless($photo && preg_match('~^data:(image/(?:jpeg|png|webp));base64,~',$photo,$m),404);
 $bytes=base64_decode(substr($photo,strlen($m[0])),true);abort_if($bytes===false,404);
 return response($bytes,200,['Content-Type'=>$m[1],'X-Content-Type-Options'=>'nosniff','Cache-Control'=>'private, no-store']);
})->whereNumber('id');
API42
cat > resources/views/author42.blade.php <<'FACE42'
<span class="avatar" aria-hidden="true" style="position:relative;overflow:hidden">{{ mb_strtoupper(mb_substr(label42($authors42,$uid42),0,1)) }}
@if($account && $authors42->get($uid42)?->has_photo)
<img src="/author-photo/{{ $uid42 }}" alt="" loading="lazy" style="position:absolute;inset:0;width:100%;height:100%;object-fit:cover;border-radius:50%" onerror="this.remove()">
@endif
</span>
FACE42
cat > resources/views/byline42.blade.php <<'BY42'
<strong>@if($account && $authors42->has($uid42))<a style="color:inherit;text-decoration:none" href="/member/{{ $uid42 }}" target="_top">{{ label42($authors42,$uid42) }}</a>@else{{ label42($authors42,$uid42) }}@endif</strong>
BY42
php <<'PHP42'
<?php
$d='resources/views/';$f=$d.'feed.blade.php';$s=file_get_contents($f);
function sub42(&$s,$a,$b){$s=str_replace($a,$b,$s,$n);if(!$n)throw new Exception('Missing '.$a);}
sub42($s,'<section id="thaoluan">',<<<'LOAD42'
@php
$authors42=authors42($posts->pluck('account_id')->concat($replies->flatten(1)->pluck('account_id'))->push($account?->id));
@endphp
<section id="thaoluan">
LOAD42);
sub42($s,'<span class="avatar" aria-hidden="true">{{ $account?\'T\':\'?\' }}</span>',"@include('author42',['uid42'=>\$account?->id])");
sub42($s,'<span class="avatar" aria-hidden="true">{{ $post->account_id?\'T\':\'?\' }}</span>',"@include('author42',['uid42'=>\$post->account_id])");
sub42($s,"<strong>{{ \$post->account_id?'Thành viên #'.\$post->account_id:'Ẩn danh' }}</strong>","@include('byline42',['uid42'=>\$post->account_id])");
sub42($s,'<span class="avatar" aria-hidden="true">T</span>',"@include('author42',['uid42'=>\$reply->account_id])");
sub42($s,'<strong>Thành viên #{{ $reply->account_id }}</strong>',"@include('byline42',['uid42'=>\$reply->account_id])");
file_put_contents($f,$s);
$f=$d.'hlinbox.blade.php';$s=file_get_contents($f);
sub42($s,'@forelse($responses as $r)',"@php(\$replyNames42=authors42(\$responses->pluck('account_id')))\n@forelse(\$responses as \$r)");
sub42($s,'Thành viên #{{ $r->account_id }}','{{ label42($replyNames42,$r->account_id) }}');file_put_contents($f,$s);
PHP42
php -l routes/social25.php
php artisan view:cache
for f in storage/framework/views/*.php; do php -l "$f" >/tmp/check42 || { cat /tmp/check42; exit 1; }; done
php artisan view:clear
FEED42


# Per-shop transfer destinations. Render VietQR locally, without remote image services.
RUN apt-get update && apt-get install -y --no-install-recommends qrencode && rm -rf /var/lib/apt/lists/* && printf test | qrencode -o /tmp/check44.png && rm /tmp/check44.png
RUN <<'BANK44'
set -eu
cat > database/migrations/2026_12_16_000044_bank.php <<'BANKM'
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\Schema;
return new class extends Migration {
 public function up():void{
 if(!Schema::hasTable('bank44'))Schema::create('bank44',function($t){$t->unsignedBigInteger('shop')->primary();$t->text('details');$t->boolean('enabled')->default(false);$t->string('hook')->nullable();});
 if(!Schema::hasTable('transfer44'))Schema::create('transfer44',function($t){$t->unsignedBigInteger('sub')->primary();$t->unsignedBigInteger('shop')->index();$t->string('code',24)->unique();$t->text('details');$t->unsignedBigInteger('amount');$t->string('source')->nullable();$t->string('external')->nullable()->unique();$t->timestamp('confirmed')->nullable();});
 }
 public function down():void{Schema::dropIfExists('transfer44');Schema::dropIfExists('bank44');}
};
BANKM
cat > routes/bank44.php <<'BANKP'
<?php
use Illuminate\Http\Request;
use Illuminate\Support\Facades\{DB,Hash,Route};
use Illuminate\Validation\ValidationException;
function banks44(){return ['970436'=>'Vietcombank','970422'=>'MBBank','970415'=>'VietinBank','970418'=>'BIDV','970405'=>'Agribank','970407'=>'Techcombank','970416'=>'ACB','970432'=>'VPBank','970423'=>'TPBank','970403'=>'Sacombank','970437'=>'HDBank','970441'=>'VIB','970448'=>'OCB','970443'=>'SHB','970431'=>'Eximbank','970426'=>'MSB','970440'=>'SeABank','970449'=>'LPBank','970454'=>'BVBank','970429'=>'SCB','970400'=>'SaigonBank','970409'=>'BacABank','970412'=>'PVcomBank','970414'=>'MBV','970419'=>'NCB','970424'=>'ShinhanBank','970425'=>'ABBANK','970427'=>'VietABank','970428'=>'NamABank','970430'=>'PGBank','970433'=>'VietBank','970438'=>'BaoVietBank','970446'=>'Co-opBank','970452'=>'KienLongBank','970434'=>'IndovinaBank','970457'=>'Woori','668888'=>'KBank','422589'=>'CIMB'];}
function vault44(){
 $secret=env('BANK_DATA_KEY')?:env('DB_PASSWORD');
 abort_unless(is_string($secret)&&strlen($secret)>=16,503,'Thiếu khóa bảo vệ dữ liệu');
 return new Illuminate\Encryption\Encrypter(hash_hkdf('sha256',$secret,32,'hoclieu-w03/bank/v1'),'AES-256-CBC');
}
function tag44($id,$s){return $id.sprintf('%02d',strlen($s)).$s;}
function payload44($d,$amount,$ref){
 $dest=tag44('00',$d['bin']).tag44('01',$d['number']);
 $info=tag44('00','A000000727').tag44('01',$dest).tag44('02','QRIBFTTA');
 $s='000201010212'.tag44('38',$info).'5303704'.tag44('54',(string)$amount).'5802VN'.tag44('62',tag44('08',$ref)).'6304';
 $crc=65535;foreach(str_split($s) as $ch){$crc^=ord($ch)<<8;for($i=0;$i<8;$i++)$crc=(($crc<<1)^(($crc&32768)?0x1021:0))&65535;}
 return $s.sprintf('%04X',$crc);
}
function image44($data,$amount,$code){
 $qr=new Symfony\Component\Process\Process(['/usr/bin/qrencode','-s','7','-m','4','-o','-']);$qr->setInput(payload44($data,$amount,$code));$qr->mustRun();return 'data:image/png;base64,'.base64_encode($qr->getOutput());
}
function vendor44($r){$v=requireRole($r,'vendor');abort_unless($v->shop_id,403);return $v;}
function verify44($r,$v){if(!is_string($r->password)||!Hash::check($r->password,$v->password))throw ValidationException::withMessages(['password'=>'Mật khẩu W03 không đúng.']);}
Route::get('/vendor/bank',function(Request $r){$v=vendor44($r);$bank=DB::table('bank44')->where('shop',$v->shop_id)->first();$d=$bank?vault44()->decrypt($bank->details):[];$shop=DB::table('shops')->find($v->shop_id);return response()->view('bank44',compact('shop','bank','d'))->header('Cache-Control','private, no-store');});
Route::post('/vendor/bank',function(Request $r){
 $v=vendor44($r);verify44($r,$v);$shop=$v->shop_id;
 if($r->input('disable')){DB::table('bank44')->where('shop',$shop)->update(['enabled'=>0]);return redirect('/vendor/bank')->with('notice','Đã tắt QR cho đơn mới.');}
 $d=$r->validate(['bin'=>['required','string',Illuminate\Validation\Rule::in(array_keys(banks44()))],'number'=>['required','string','regex:/^[0-9]{5,19}$/D','confirmed'],'holder'=>['required','string','min:2','max:80','regex:/^[\pL\pM\d .&\x27-]+$/u']],['number.confirmed'=>'Hai số tài khoản không trùng khớp.','number.regex'=>'Số tài khoản gồm 5–19 chữ số.']);
 $d['holder']=mb_strtoupper(trim($d['holder']));
 DB::transaction(function()use($r,$shop,$d){
 DB::table('shops')->lockForUpdate()->find($shop);$old=DB::table('bank44')->where('shop',$shop)->lockForUpdate()->first();$oldData=$old?vault44()->decrypt($old->details):[];
 $changed=$oldData!==$d;
 if($changed && DB::table('transfer44')->where('shop',$shop)->whereNull('confirmed')->exists())throw ValidationException::withMessages(['bank'=>'Còn đơn QR chờ thanh toán. Hãy đối soát trước khi đổi tài khoản nhận.']);
 $hook=$changed?null:($old->hook??null);
 if($r->boolean('remove_hook'))$hook=null;
 elseif($r->filled('current_password')){$r->validate(['current_password'=>'string|min:24|max:160|regex:/^[A-Za-z0-9._-]+$/']);$hook=hash('sha256',$r->current_password);}
 DB::table('bank44')->updateOrInsert(['shop'=>$shop],['details'=>vault44()->encrypt($d),'enabled'=>$r->boolean('enable'),'hook'=>$hook]);
 });return redirect('/vendor/bank')->with('notice','Đã lưu thiết lập nhận tiền.');
})->middleware('throttle:6,1');
function create44($id){
 foreach(DB::table('shop_orders')->where('order_id',$id)->orderBy('shop_id')->get() as $sub){
 $bank=DB::table('bank44')->where('shop',$sub->shop_id)->where('enabled',1)->lockForUpdate()->first();
 if(!$bank)throw ValidationException::withMessages(['payment'=>$sub->shop_name.' chưa bật nhận tiền QR. Hãy chọn phương thức khác.']);
 $amount=$sub->subtotal+$sub->shipping-$sub->discount;
 if($amount<1||$amount>999999999999)throw ValidationException::withMessages(['payment'=>'Số tiền không phù hợp để chuyển khoản.']);
 DB::table('transfer44')->insert(['sub'=>$sub->id,'shop'=>$sub->shop_id,'details'=>$bank->details,'amount'=>$amount,'code'=>'W03'.strtoupper(bin2hex(random_bytes(6)))]);
 }
 DB::table('shop_orders')->where('order_id',$id)->update(['status'=>'pending']);
}
function receive44($sub,$shop,$source,$external=null){
 $item=DB::table('shop_orders')->where('shop_id',$shop)->find($sub);abort_unless($item,404);
 $parent=DB::table('orders')->where('payment','vietqr')->lockForUpdate()->find($item->order_id);abort_unless($parent,409);
 $bill=DB::table('transfer44')->where('sub',$sub)->where('shop',$shop)->lockForUpdate()->first();abort_unless($bill,404);
 if($bill->confirmed)return;
 abort_unless(DB::table('shop_orders')->where('id',$sub)->where('status','pending')->update(['status'=>'paid']),409);
 DB::table('transfer44')->where('sub',$sub)->update(['confirmed'=>now(),'source'=>$source,'external'=>$external]);
 if(!DB::table('shop_orders')->where('order_id',$parent->id)->where('status','pending')->exists())DB::table('orders')->where('id',$parent->id)->update(['paid_at'=>now()]);
}
Route::post('/vendor/received/{id}',function(Request $r,int $id){$v=vendor44($r);verify44($r,$v);$r->validate(['received'=>'accepted']);DB::transaction(fn()=>receive44($id,$v->shop_id,'vendor:'.$v->id));return redirect('/orders#order-'.$id)->with('notice','Đã ghi nhận tiền vào tài khoản.');})->middleware('throttle:8,1');
Route::post('/sepay/credit/{shop}',function(Request $r,int $shop){
 $bank=DB::table('bank44')->where('shop',$shop)->first();$auth=$r->header('Authorization','');
 abort_unless($bank && $bank->hook && str_starts_with($auth,'Apikey ') && hash_equals($bank->hook,hash('sha256',substr($auth,7))),403);
 $ok=response()->json(['success'=>true]);if($r->input('transferType')!=='in')return $ok;
 $body=strtoupper((string)$r->input('content'));if(!preg_match('/(?<![A-Z0-9])W03[A-F0-9]{12}(?![A-Z0-9])/',$body,$m))return $ok;
 $bill=DB::table('transfer44')->where('shop',$shop)->where('code',$m[0])->first();if(!$bill||$bill->confirmed)return $ok;
 $dest=vault44()->decrypt($bill->details);
 if((string)$r->input('accountNumber')!==$dest['number'] || (string)$r->input('transferAmount')!==(string)$bill->amount || !preg_match('/^[1-9][0-9]{0,19}$/D',(string)$r->input('id')))return $ok;
 $ext='sepay:'.$shop.':'.$r->input('id');if(!DB::table('transfer44')->where('external',$ext)->exists())DB::transaction(fn()=>receive44($bill->sub,$shop,'sepay',$ext));return $ok;
})->whereNumber('shop')->withoutMiddleware([Illuminate\Foundation\Http\Middleware\ValidateCsrfToken::class])->middleware('throttle:90,1');
BANKP

cat > resources/views/bank44.blade.php <<'PAGE44'
<!doctype html><html lang="vi"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Thiết lập thanh toán · Học Liệu</title><script src="/theme.js"></script><link rel="stylesheet" href="/style.css"><style>.pay44{width:min(94%,700px);margin:30px auto;overflow-wrap:anywhere;line-height:1.55}.pay44 form,.pay44 label{display:grid;gap:8px}.pay44 form{gap:18px}.pay44 input,.pay44 select{width:100%;max-width:100%;box-sizing:border-box}.pay44 .tick{display:flex;align-items:center}.pay44 input[type=checkbox]{width:18px;height:18px;min-height:0;flex:none}.pay44 .warning{padding:14px;border:1px solid #d39842;border-radius:12px}.pay44 h1{font-size:26px}.pay44 summary{cursor:pointer;font-weight:700}.pay44 code{word-break:break-all}</style></head>
<body><main class="pay44"><a href="/account">← Quản lý gian hàng</a><section class="panel" style="margin-top:18px"><strong>{{ $shop->name }}</strong><h1>Thiết lập thanh toán</h1>
<p>VietQR · {{ $bank?->enabled?'Đang bật':'Đang tắt' }} · {{ $bank?->hook?'Đã lưu khóa SePay, cần kiểm tra kết nối':'Người bán xác nhận thủ công' }}</p>
@if(session('notice'))<p role="status">{{ session('notice') }}</p>@endif
@if($errors->any())<p class="warning" role="alert">{{ $errors->first() }}</p>@endif
<p class="warning">W03 là website thử nghiệm. Quét VietQR và xác nhận trong ứng dụng ngân hàng có thể chuyển tiền thật. Chỉ dùng thông tin giả lập khi demo. Không nhập mật khẩu ngân hàng, PIN hoặc OTP.</p>
<form action="/vendor/bank" method="post" autocomplete="off">@csrf
<label>Ngân hàng<select required name="bin"><option value="">Chọn ngân hàng</option>@foreach(banks44() as $bin=>$name)<option value="{{ $bin }}" @selected(($d['bin']??'')==(string)$bin)>{{ $name }}</option>@endforeach</select></label>
<label>Số tài khoản nhận tiền<input name="number" inputmode="numeric" maxlength="19" pattern="[0-9]{5,19}" value="{{ $d['number']??'' }}" required></label>
<label>Nhập lại số tài khoản<input name="number_confirmation" inputmode="numeric" maxlength="19" required></label>
<label>Tên chủ tài khoản<input name="holder" maxlength="80" value="{{ $d['holder']??'' }}" placeholder="NGUYEN VAN A" required></label>
<label class="tick"><input type="checkbox" name="enable" value="1" @checked($bank?->enabled)>Bật nhận chuyển khoản VietQR cho đơn mới</label>
<small>Người đặt hàng sẽ thấy ngân hàng, số tài khoản và tên người nhận. Hệ thống tự tạo mã QR theo số tiền từng đơn. Tên chủ tài khoản do bạn khai báo, chưa được ngân hàng xác minh.</small>
<details><summary>Tự động xác nhận bằng SePay (tùy chọn)</summary><p>Liên kết đúng tài khoản nhận tại SePay. Tạo webhook tiền vào, chọn xác thực API Key, gửi JSON đến địa chỉ sau.</p><code>{{ url('/sepay/credit/'.$shop->id) }}</code>
<label>Khóa webhook SePay<input type="password" name="current_password" minlength="24" maxlength="160" autocomplete="new-password" placeholder="Để trống nếu chưa kết nối"></label><small>Nhập cùng khóa ngẫu nhiên dài ít nhất 24 ký tự đã cấu hình ở SePay. Chỉ dùng chữ, số, dấu chấm, gạch ngang hoặc gạch dưới. Đổi tài khoản nhận sẽ xóa khóa cũ.</small>
@if($bank?->hook)<label class="tick"><input type="checkbox" name="remove_hook" value="1">Ngắt kết nối SePay</label>@endif
</details>
<label>Mật khẩu đăng nhập W03 để xác nhận<input type="password" name="password" required autocomplete="current-password"></label>
<button>Lưu thiết lập thanh toán</button>
@if($bank?->enabled)<button name="disable" value="1" formnovalidate>Tắt QR cho đơn mới</button>@endif
</form></section></main></body></html>
PAGE44
cat > resources/views/transfer44.blade.php <<'BILL44'
@if(in_array($account?->role,['buyer','vendor']))
@php($bill44=DB::table('transfer44')->where('sub',$sub44)->first())
@if($bill44 && !$bill44->confirmed)
@php($dest44=vault44()->decrypt($bill44->details))
<div class="panel" style="margin:16px 0;overflow-wrap:anywhere"><h3>Chuyển khoản VietQR · {{ number_format($bill44->amount,0,',','.') }} ₫</h3>
@if($account->role==='buyer')
<p><strong>QR chuyển tiền thật. Không xác nhận giao dịch khi thử nghiệm.</strong></p>
<img alt="VietQR đơn con {{ $sub44 }}" style="width:min(100%,250px);border-radius:12px;display:block" src="{{ image44($dest44,$bill44->amount,$bill44->code) }}">
<p>{{ banks44()[$dest44['bin']] }} · <strong>{{ $dest44['number'] }}</strong><br>Chủ tài khoản do cửa hàng cung cấp · {{ $dest44['holder'] }}</p>
<p>Nội dung chuyển khoản · <strong>{{ $bill44->code }}</strong></p><p>Đối chiếu tên người nhận trên ứng dụng ngân hàng. Giữ nguyên số tiền và nội dung. Nếu đã chuyển, đừng chuyển lại. Chờ xác nhận từ ngân hàng hoặc gian hàng.</p><a href="/orders#order-{{ $sub44 }}">Kiểm tra trạng thái</a>
@elseif($account->shop_id==$bill44->shop)
<details><summary>Đối soát chuyển khoản · {{ $bill44->code }}</summary><form method="post" action="/vendor/received/{{ $sub44 }}">@csrf
<p>Kiểm tra trong tài khoản ngân hàng trước khi xác nhận. Không dựa vào ảnh biên lai.</p>
<label><input type="checkbox" name="received" value="1" style="width:18px;min-height:0" required> Tôi đã nhận đủ tiền với đúng mã {{ $bill44->code }}</label>
<p><input name="password" type="password" required aria-label="Mật khẩu W03" placeholder="Mật khẩu W03" autocomplete="current-password"></p><button>Xác nhận đã nhận tiền</button></form></details>
@endif
</div>
@endif
@endif
BILL44
php <<'WIRE44'
<?php
function swap44($file,$old,$new){$s=str_replace($old,$new,file_get_contents($file),$n);if(!$n)throw new Exception('Missing '.$old);file_put_contents($file,$s);}
$d='resources/views/';$a=$d.'account.blade.php';$m=$d.'market.blade.php';$w='routes/web.php';
file_put_contents($w,"\nrequire __DIR__.'/bank44.php';\n",FILE_APPEND);
swap44($w,'in:cod,vnpay','in:cod,vnpay,vietqr');
swap44($w,"if(\$data['payment']==='vnpay')DB::table('shop_orders')","if(\$data['payment']==='vietqr')create44(\$id);\n    if(\$data['payment']==='vnpay')DB::table('shop_orders')");
swap44($d.'card25.blade.php','<button type="button" data-popup="edit26">',<<<'MENU44'

@if(account(request())?->role==='vendor')
<a href="/vendor/bank" target="_top">Thiết lập thanh toán</a>
@endif
<button type="button" data-popup="edit26">
MENU44);
swap44($a,'<h2>SKU của gian hàng</h2>','<p><a href="/vendor/bank">Thiết lập thanh toán · VietQR</a></p><h2>SKU của gian hàng</h2>');
swap44($m,'<option value="cod">',<<<'OPTION44'
<option value="cod">
OPTION44);
swap44($m,'Khi nhận hàng (COD)</option>',<<<'CHOICE44'
Khi nhận hàng (COD)</option>
@if(count($cart)>0 && DB::table('bank44')->whereIn('shop',array_keys($cart))->where('enabled',1)->count()===count($cart))
<option value="vietqr">VietQR · chuyển tiền thật theo từng shop</option>
@else
<option disabled>VietQR · có shop chưa bật QR</option>
@endif
CHOICE44);
swap44($a,"@if(\$account->role==='buyer' && \$order->status==='pending')",<<<'ORDER44'
@if($parent->payment==='vietqr' && $order->status==='pending')
@include('transfer44',['sub44'=>$order->id])
@endif
@if($account->role==='buyer' && $order->status==='pending' && $parent->payment==='vnpay')
ORDER44);
$anchor="@include('order31',['shopKey31'=>\$suborder->id])";
swap44($m,$anchor,$anchor."\n".<<<'CART44'
@if($order->payment==='vietqr' && $suborder->status==='pending')
@include('transfer44',['sub44'=>$suborder->id])
@endif
CART44);
WIRE44
php -l routes/bank44.php
php -l routes/web.php
php -l database/migrations/2026_12_16_000044_bank.php
php artisan view:cache
for f in storage/framework/views/*.php; do php -l "$f" >/tmp/check44 || { cat /tmp/check44; exit 1; }; done
php artisan view:clear
BANK44


# Seller preview without writing settings or generating an order.
RUN <<'PREVIEW45'
set -eu
php <<'PHP45'
<?php
$f='routes/bank44.php';$s=file_get_contents($f);
$s=str_replace("\$s='000201010212'.tag44('38',\$info).'5303704'.tag44('54',(string)\$amount).'5802VN'.tag44('62',tag44('08',\$ref)).'6304';", <<<'QR45'
$s=($amount?'000201010212':'000201010211').tag44('38',$info).'5303704'.($amount?tag44('54',(string)$amount):'').'5802VN'.($ref?tag44('62',tag44('08',$ref)):'').'6304';
QR45,$s,$n);if(!$n)throw new Exception('QR payload missing');
$needle='DB::transaction(function()use($r,$shop,$d){';
$s=str_replace($needle,<<<'VIEW45'
if($r->boolean('preview')){
 $d=vault44()->decrypt(vault44()->encrypt($d));
 $preview=image44($d,0,'');$bank=DB::table('bank44')->where('shop',$shop)->first();$shop=DB::table('shops')->find($shop);
 return response()->view('bank44',compact('shop','bank','d','preview'))->header('Cache-Control','private, no-store');
}
VIEW45
."\n".$needle,$s,$n);if(!$n)throw new Exception('Preview anchor missing');file_put_contents($f,$s);
$f='resources/views/bank44.blade.php';$s=file_get_contents($f);
$s=str_replace('<form action="/vendor/bank"',<<<'IMAGE45'
@if(isset($preview)||isset($d['number']))
<section style="text-align:center;margin:18px 0"><strong>{{ isset($preview)?'Xem trước · Chưa lưu thay đổi':'QR nhận tiền đã lưu' }}</strong>
<img style="display:block;width:min(230px,100%);margin:12px auto;border-radius:12px" alt="VietQR nhận tiền của gian hàng" src="{{ $preview??image44($d,0,'') }}">
<div>{{ banks44()[$d['bin']] }} · {{ $d['number'] }}</div><strong>{{ $d['holder'] }}</strong><p>QR này không có số tiền hay mã đơn. Khách cần quét QR riêng trong đơn để đối soát.</p></section>
@endif
<form action="/vendor/bank"
IMAGE45,$s,$n);if(!$n)throw new Exception('Missing form');
$s=str_replace('<button>Lưu thiết lập thanh toán</button>','<button type="submit" name="preview" value="1" style="background:transparent;color:inherit;border:1px solid var(--line)">Xem trước QR · Không lưu</button><button>Lưu thiết lập thanh toán</button>',$s);file_put_contents($f,$s);
PHP45
php -l routes/bank44.php
php artisan view:cache
for f in storage/framework/views/*.php; do php -l "$f" >/dev/null; done
php artisan view:clear
PREVIEW45

ENV SESSION_DRIVER=database SESSION_TABLE=w03_sessions SESSION_ENCRYPT=true
RUN <<'SAFE46'
set -eu
cat > database/migrations/2026_12_17_000046_guard.php <<'M46'
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\Schema;
return new class extends Migration {
 public function up():void{
 if(!Schema::hasTable('w03_sessions'))Schema::create('w03_sessions',function($t){$t->string('id')->primary();$t->unsignedBigInteger('user_id')->nullable()->index();$t->string('ip_address',45)->nullable();$t->text('user_agent')->nullable();$t->longText('payload');$t->integer('last_activity')->index();});
 if(!Schema::hasTable('holds46'))Schema::create('holds46',function($t){$t->unsignedBigInteger('parent')->primary();$t->dateTime('deadline')->index();$t->string('method');$t->dateTime('closed')->nullable();});
 if(!Schema::hasTable('review46'))Schema::create('review46',function($t){$t->unsignedBigInteger('sub')->primary();$t->unsignedBigInteger('actor');$t->dateTime('checked');});
 }
};
M46
cat > routes/guard46.php <<'R46'
<?php
use Illuminate\Support\Facades\{DB,Route};
use Illuminate\Http\Request;
function release46($id,$method,$actor=null,$sub=null){
 return DB::transaction(function()use($id,$method,$actor,$sub){
 $o=DB::table('orders')->where('payment',$method)->lockForUpdate()->find($id);
 if(!$o||$o->paid_at)return false;
 $hold=DB::table('holds46')->where('parent',$id)->whereNull('closed')->where('deadline','<=',now())->lockForUpdate()->first();
 if(!$hold)return false;
 $rows=DB::table('shop_orders')->where('order_id',$id)->lockForUpdate()->get();
 if(!$rows->count()||$rows->where('status','!=','pending')->count())return false;
 $ids=$rows->pluck('id');
 if($method==='vietqr'){
 abort_unless($actor&&$rows->where('shop_id',$actor->shop_id)->where('id',$sub)->count(),403);
 if(DB::table('transfer44')->whereIn('sub',$ids)->whereNotNull('confirmed')->exists())return false;
 DB::table('review46')->updateOrInsert(['sub'=>$sub],['actor'=>$actor->id,'checked'=>now()]);
 if(DB::table('review46')->whereIn('sub',$ids)->count()!==$ids->count())return 'waiting';
 }
 if($o->voucher)DB::table('vouchers')->where('code',strtoupper(trim($o->voucher)))->increment('remaining');
 foreach(DB::table('order_items')->whereIn('shop_order_id',$ids)->orderBy('variant_id')->get() as $i)DB::table('variants')->where('id',$i->variant_id)->increment('stock',$i->quantity);
 DB::table('shop_orders')->whereIn('id',$ids)->update(['status'=>'cancelled']);
 DB::table('holds46')->where('parent',$id)->update(['closed'=>now()]);return true;
 },3);
}
function sweep46(){
 $due=DB::table('holds46 as h')->join('orders as o','o.id','=','h.parent')->whereNull('o.paid_at')->whereNull('h.closed')->where('h.method','vnpay')->where('h.deadline','<=',now())->orderBy('h.deadline')->limit(25)->pluck('h.parent');
 foreach($due as $id)release46($id,'vnpay');
}
Route::post('/vendor/unpaid/{id}',function(Request $r,int $id){
 $v=vendor44($r);verify44($r,$v);$r->validate(['unpaid'=>'accepted']);
 $s=DB::table('shop_orders')->where('shop_id',$v->shop_id)->find($id);abort_unless($s,404);
 $ok=release46($s->order_id,'vietqr',$v,$id);
 return redirect('/orders#order-'.$id)->with('notice',match($ok){true=>'Đã hủy đơn và hoàn tồn kho.', 'waiting'=>'Đang chờ các cửa hàng còn lại đối soát.',default=>'Đơn đã thay đổi hoặc có khoản đã nhận. Vui lòng đối soát lại.'});
})->middleware('throttle:6,1');
function name46($id){static $names=[];return $names[$id]??=label42(authors42([$id]),$id);}
function events46($a){
 $me=$a->id;
 $likes=DB::table('discussion_likes as l')->join('discussions as d','d.id','=','l.discussion_id')->where('d.account_id',$me)->where('l.account_id','<>',$me)->orderByDesc('d.id')->orderBy('l.account_id')->limit(100)->get(['l.discussion_id','l.account_id']);
 $notes=DB::table('exchange_notes')->where('recipient',$me)->max('id');
 $deals=DB::table('exchange_deals as e')->join('exchange_posts as p','e.post_id','=','p.id')->where(fn($q)=>$q->where('p.account_id',$me)->orWhere('e.buyer',$me))->orderByDesc('e.id')->limit(30)->get(['e.id','e.state','p.title']);
 $classes=$a->role==='teacher'?DB::table('lesson_bookings as b')->join('lessons as l','l.id','=','b.lesson_id')->where('l.account_id',$me)->orderByDesc('l.id')->orderBy('b.account_id')->get(['l.id','l.title','b.account_id']):collect();
 return compact('likes','notes','deals','classes');
}
function bell46($stamp,$events){if(!$events['notes']&&$events['likes']->isEmpty()&&$events['classes']->isEmpty()&&$events['deals']->isEmpty())return $stamp;return hash('sha256',$stamp.json_encode($events));}
\Illuminate\Support\Facades\Event::listen(\Illuminate\Routing\Events\RouteMatched::class,function($e){if($e->request->is('orders'))sweep46();});
R46
printf "\nrequire __DIR__.'/guard46.php';\n" >> routes/web.php
php <<'EDIT46'
<?php
function edit46($f,$a,$b){$s=str_replace($a,$b,file_get_contents($f),$n);if(!$n)throw new Exception('Missing '.$f.' '.$a);file_put_contents($f,$s);}
$d='resources/views/';$w='routes/web.php';$p='routes/marketplace.php';$b='routes/bank44.php';$t=$d.'transfer44.blade.php';$m=$d.'market.blade.php';$a=$d.'account.blade.php';$h=$d.'hlinbox.blade.php';
edit46('boot.sh','if [ -z "${APP_KEY:-}" ]; then',<<<'BOOT'
DB_PASSWORD="${DB_PASSWORD:-}"
if [ -z "${APP_KEY:-}" ] && [ "${#DB_PASSWORD}" -ge 24 ]; then
 export APP_KEY="base64:$(php -r 'echo base64_encode(hash_hkdf("sha256",getenv("DB_PASSWORD"),32,"w03/session/v1"));')"
fi
if [ -z "${APP_KEY:-}" ]; then
BOOT);
edit46($m,'action="/checkout">@csrf','action="/checkout">@csrf<input type="hidden" name="attempt" value="{{ Illuminate\Support\Str::uuid() }}">');
edit46($w,'$id = $checkout->place(',<<<'PAY'
$request->validate(['attempt'=>'required|uuid']);
DB::table('accounts')->where('id',$account->id)->lockForUpdate()->firstOrFail();
$key=$request->input('attempt');
if(DB::table('orders')->where('checkout_key',$key)->exists())throw \Illuminate\Validation\ValidationException::withMessages(['cart'=>'Yêu cầu này đã được xử lý. Vui lòng kiểm tra Đơn hàng.']);
$id = $checkout->place(
PAY);
edit46($w,"(string) Str::uuid(),\n        \$account->id,", "\$key,\n        \$account->id,");
edit46($w,"if(\$data['payment']==='vietqr')create44(\$id);",<<<'HOLD'
if($data['payment']!=='cod')DB::table('holds46')->insert(['parent'=>$id,'method'=>$data['payment'],'deadline'=>now()->addMinutes($data['payment']==='vnpay'?30:1440)]);
if($data['payment']==='vietqr')create44($id);
HOLD);
foreach(['$hlPage = function (Request $request, Checkout $checkout) {',"Route::post('/checkout', function (Request \$request, Checkout \$checkout) {"] as $x)edit46($w,$x,$x."\nif(\$request->is('cart','checkout','/'))sweep46();");
edit46($p,'abort_unless($o && vnpReady(),404);',<<<'VNP'
abort_unless($o && vnpReady(),404);
$deadline=DB::table('holds46')->where('parent',$id)->value('deadline');
if(($deadline&&now()->addMinutes(15)->gt($deadline))||!DB::table('shop_orders')->where('order_id',$id)->where('status','pending')->exists())return redirect('/orders')->with('notice','Đã hết thời gian mở phiên thanh toán. Chờ đối soát và kiểm tra lại đơn hàng.');
VNP);
edit46($p,"if(\$o->paid_at)return", "if(!DB::table('shop_orders')->where('order_id',\$o->id)->where('status','pending')->exists()&&!\$o->paid_at)return \$reply('01','Order closed');\n        if(\$o->paid_at)return");
edit46($p,"redirect('/account')->with('notice','Xem trạng thái", "redirect('/orders')->with('notice','Xem trạng thái");
edit46($p,"return redirect('/account');\n});\nRoute::post('/save", "return redirect('/orders');\n});\nRoute::post('/save");
edit46($b,"->whereNull('confirmed')->exists()","->whereNull('confirmed')->whereIn('sub',DB::table('shop_orders')->select('id')->where('status','pending'))->exists()");
edit46($t,"@if(\$account->role==='buyer')",<<<'QR'
<?php
$pid46=DB::table('shop_orders')->where('id',$sub44)->value('order_id');
$limit46=DB::table('holds46')->where('parent',$pid46)->value('deadline');
$expired46=$limit46&&now()->gte($limit46)&&!DB::table('shop_orders')->where('order_id',$pid46)->where('status','!=','pending')->exists();
?>
@if($expired46 && $account->role==='buyer')
<p>QR hết hạn. Không chuyển thêm tiền. Nếu đã chuyển, liên hệ cửa hàng với mã {{ $bill44->code }} để đối soát.</p>
@elseif($account->role==='buyer')
@if($limit46 && now()->lt($limit46))
<p>Vui lòng chuyển trước {{ \Carbon\Carbon::parse($limit46)->timezone('Asia/Ho_Chi_Minh')->format('H:i d/m/Y') }} (giờ Việt Nam).</p>
@endif
QR);
edit46($t,'<details><summary>Đối soát chuyển khoản',<<<'CHECK'
@if($expired46)
<details><summary>QR quá hạn · kiểm tra chưa nhận tiền</summary>
<form method="post" action="/vendor/unpaid/{{ $sub44 }}">@csrf
<label><input type="checkbox" name="unpaid" value="1" required> Đã kiểm tra sao kê và xác minh với người mua chưa chuyển tiền. Hủy khi tất cả shop đồng ý.</label>
<input type="password" name="password" placeholder="Mật khẩu W03" autocomplete="current-password" required><button>Xác nhận chưa nhận tiền</button></form></details>
@endif
<details><summary>Đối soát chuyển khoản
CHECK);
edit46($d.'exchange.blade.php','Thành viên #{{ $peer }}','{{ name46($peer) }}');
edit46($d.'exchange.blade.php',"'Thành viên #'.\$peer",'name46($peer)');
edit46($d.'exchange.blade.php','Hồ sơ người đăng · #{{ $ad->account_id }}','Hồ sơ · {{ name46($ad->account_id) }}');
edit46($d.'deals16.blade.php',"'Nhận từ thành viên #'.\$d->buyer","'Nhận từ '.name46(\$d->buyer)");
edit46($d.'profile16.blade.php',"Hồ sơ thành viên #{{ request()->integer('profile') }}","Hồ sơ · {{ name46(request()->integer('profile')) }}");
edit46('app/Seen40.php','self::stamp($own,$reply)','bell46(self::stamp($own,$reply),events46($a))');
edit46($h,'<h2 data-read40="notifications"',<<<'BELL'
<?php $events46=events46($account); ?>
<h2>Hoạt động của bạn</h2>
@if($events46['notes'])
<p><a href="/exchange?inbox=1">Xem tin nhắn trao đổi</a></p>
@endif
@foreach($events46['deals'] as $e46)
<p><a href="/exchange?deals=1">{{ $e46->title }} · {{ ['waiting'=>'Chờ xác nhận','accepted'=>'Đã hẹn','cancelled'=>'Đã hủy','done'=>'Hoàn tất'][$e46->state]??'Cập nhật lịch hẹn' }}</a></p>
@endforeach
@foreach($events46['classes']->groupBy('id') as $c46)
<p><a href="/class/{{ $c46->first()->id }}">{{ $c46->first()->title }} · {{ $c46->count() }} học viên đăng ký</a></p>
@endforeach
@foreach($events46['likes']->groupBy('discussion_id') as $l46)
<p><a href="/discussion?thread={{ $l46->first()->discussion_id }}#post-{{ $l46->first()->discussion_id }}">{{ name46($l46->first()->account_id) }}{{ $l46->count()>1?' và những người khác':'' }} đã thích bài viết của bạn</a></p>
@endforeach
<h2 data-read40="notifications"
BELL);
edit46($h,"\\App\\Seen40::stamp(\$updates,\$responses->max('id'))","bell46(\\App\\Seen40::stamp(\$updates,\$responses->max('id')),\$events46)");
EDIT46
sh -n boot.sh
for f in routes/*.php app/*.php database/migrations/*46_guard.php; do php -l "$f"; done
php artisan view:cache
for f in storage/framework/views/*.php; do php -l "$f" >/dev/null; done
php artisan view:clear
SAFE46

RUN <<'WORK47'
set -eu
cat > database/migrations/2026_12_18_000047_support.php <<'M47'
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\Schema;
return new class extends Migration {
 function up():void{
 if(!Schema::hasTable('flags47'))Schema::create('flags47',function($t){$t->unsignedBigInteger('owner');$t->string('kind',12);$t->unsignedBigInteger('target');$t->primary(['owner','kind','target']);});
 if(!Schema::hasTable('cases47'))Schema::create('cases47',function($t){$t->id();$t->unsignedBigInteger('owner')->index();$t->unsignedBigInteger('sub')->nullable()->unique();$t->unsignedBigInteger('shop')->nullable()->index();$t->string('state');$t->text('reason');$t->timestamps();});
 if(!Schema::hasTable('actions47'))Schema::create('actions47',function($t){$t->id();$t->unsignedBigInteger('actor');$t->unsignedBigInteger('ticket')->index();$t->string('event');$t->text('note')->nullable();$t->dateTime('created_at');});
 }
};
M47
cat > routes/support47.php <<'R47'
<?php
use Illuminate\Support\Facades\{DB,Route};
use Illuminate\Http\Request;
function flag47($owner,$kind,$target){return compact('owner','kind','target');}
function allow47($me,$peer){if($peer&&DB::table('flags47')->where(flag47($me,'person',$peer))->orWhere(fn($q)=>$q->where(flag47($peer,'person',$me)))->exists())throw \Illuminate\Validation\ValidationException::withMessages(['body'=>'Cuộc trò chuyện đã bị chặn.']);}
function redact47($rows,$owner,$kind){$ids=DB::table('flags47')->where(compact('owner','kind'))->whereIn('target',$rows->pluck('id'))->pluck('target')->flip();foreach($rows as $m)if($ids->has($m->id)){$m->body='Tin nhắn đã ẩn';$m->hidden=true;}return $rows;}
Route::post('/chat-tools/{kind}/{id}',function(Request $r,string $kind,int $id){
 $me=member25($r);abort_unless((string)$me===$r->header('X-W03-Account'),409);
 $op=$r->validate(['op'=>'required|in:hide,recall,block,unblock'])['op'];$flag=flag47($me,$kind,$id);
 if($kind==='person'){
 abort_unless($me!=$id&&DB::table('accounts')->where('id',$id)->exists()&&in_array($op,['block','unblock']),422);
 if($op==='block')DB::table('flags47')->insertOrIgnore($flag);else DB::table('flags47')->where($flag)->delete();return response()->noContent();}
 $table=match($kind){'dm'=>'dm25','room'=>'class_lines',default=>abort(404)};
 $m=DB::table($table)->find($id);abort_unless($m,404);
 if($kind==='room')room19($r,$m->lesson_id);
 abort_unless($m->sender==$me||$m->recipient==$me||($kind==='room'&&!$m->recipient),403);
 if($op==='recall'){abort_unless($m->sender==$me,403);DB::table($table)->where('id',$id)->where('sender',$me)->update(['body'=>'Tin nhắn đã thu hồi']);}
 elseif($op==='hide')DB::table('flags47')->insertOrIgnore($flag);else abort(422);
 return response()->noContent();
})->middleware('throttle:40,1');
function cases47($u){$q=DB::table('cases47');if($u->role!=='admin')$q->where(function($q)use($u){$q->where('owner',$u->id);if($u->role==='vendor'&&$u->shop_id)$q->orWhere('shop',$u->shop_id);});return $q;}
function labels47(){return ['open'=>'Đang tiếp nhận','approve'=>'Đồng ý trả hàng','returned'=>'Shop đã nhận lại hàng','sent'=>'Shop báo đã hoàn tiền','received'=>'Người mua đã nhận tiền','reject'=>'Từ chối','appeal'=>'Chờ quản trị xử lý','resolved'=>'Đã xử lý'];}
function choices47($u,$c){
 if($c->owner==$u->id)return match($c->state){'sent'=>['received','appeal'],'reject','approve','returned'=>['appeal'],default=>[]};
 if($u->role==='admin')return match($c->state){'open'=>$c->sub?['approve','reject']:['resolved','reject'],'appeal'=>['resolved'],default=>[]};
 if($u->role==='vendor'&&$u->shop_id&&$u->shop_id==$c->shop)return match($c->state){'open'=>['approve','reject'],'approve'=>['returned'],'returned'=>['sent'],default=>[]};return [];
}
function log47($u,$id,$event,$note=null){DB::table('actions47')->insert(['actor'=>$u->id,'ticket'=>$id,'event'=>$event,'note'=>$note,'created_at'=>now()]);}
Route::get('/support',function(Request $r){$u=account($r);abort_unless($u,403);$cases=cases47($u)->latest('updated_at')->paginate(20);$logs=DB::table('actions47')->whereIn('ticket',$cases->pluck('id'))->orderBy('id')->get()->groupBy('ticket');return response()->view('support47',compact('u','cases','logs'))->header('Cache-Control','private, no-store');});
Route::post('/support',function(Request $r){$u=account($r);abort_unless($u,403);$d=$r->validate(['reason'=>'required|string|min:8|max:1500','sub'=>'nullable|integer|min:1']);
 DB::transaction(function()use($u,$d){$s=null;if(!empty($d['sub'])){
 $s=DB::table('shop_orders as s')->join('orders as o','o.id','=','s.order_id')->where('o.account_id',$u->id)->where('s.status','delivered')->where('s.id',$d['sub'])->lockForUpdate()->first(['s.id','s.shop_id']);abort_unless($s&&$u->role==='buyer',403);
 if(DB::table('cases47')->where('sub',$s->id)->exists())throw \Illuminate\Validation\ValidationException::withMessages(['sub'=>'Đã có yêu cầu cho đơn này. Xem mục Hỗ trợ.']);}
 $id=DB::table('cases47')->insertGetId(['owner'=>$u->id,'sub'=>$s?->id,'shop'=>$s?->shop_id,'state'=>'open','reason'=>$d['reason'],'created_at'=>now(),'updated_at'=>now()]);log47($u,$id,'open');});return redirect('/support');})->middleware('throttle:6,1');
Route::post('/support/{id}',function(Request $r,int $id){$u=account($r);abort_unless($u,403);$d=$r->validate(['action'=>'required|string','note'=>'required|string|min:4|max:800','expected'=>'required|string']);
 DB::transaction(function()use($u,$id,$d){$c=cases47($u)->where('id',$id)->lockForUpdate()->first();abort_unless($c,403);if($c->state!==$d['expected']||!in_array($d['action'],choices47($u,$c),true))throw \Illuminate\Validation\ValidationException::withMessages(['action'=>'Trạng thái đã thay đổi. Hãy kiểm tra lại.']);DB::table('cases47')->where('id',$id)->update(['state'=>$d['action'],'updated_at'=>now()]);log47($u,$id,$d['action'],$d['note']);});return redirect('/support');})->middleware('throttle:15,1');
R47
printf "\nrequire __DIR__.'/support47.php';\n" >> routes/web.php
cat > resources/views/support47.blade.php <<'V47'
<!doctype html><html lang="vi"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Hỗ trợ · Học Liệu</title><link rel="stylesheet" href="/style.css"><style>main{max-width:850px;margin:auto;padding:18px;overflow-wrap:anywhere}form{display:grid;gap:12px}textarea{width:100%;min-height:80px}article{margin:16px 0}nav{display:flex;gap:16px;flex-wrap:wrap}</style></head><body><main>
<nav><a href="/">Học Liệu</a><a href="/orders">Đơn hàng</a><a href="/account">Tài khoản</a></nav><h1>Hỗ trợ và khiếu nại</h1>
@if($errors->any())<p role="alert">{{ $errors->first() }}</p>@endif
<details class="panel"><summary>Gửi báo cáo vi phạm hoặc khiếu nại</summary><form method="post" action="/support">@csrf<textarea name="reason" required minlength="8" maxlength="1500" placeholder="Nêu sự việc, tên tài khoản và liên kết liên quan. Không gửi mật khẩu hoặc thông tin ngân hàng."></textarea><button>Gửi quản trị viên</button></form></details>
<p>Yêu cầu trả hàng được tạo tại Đơn hàng. Chỉ xác nhận hoàn tiền sau khi kiểm tra giao dịch. Website không tự chuyển tiền.</p>
@forelse($cases as $c)
<article class="panel"><h3>{{ $c->sub?'Trả hàng · Đơn con #'.$c->sub:'Báo cáo #'.$c->id }} · {{ labels47()[$c->state] }}</h3><p>{{ $c->reason }}</p>
@foreach($logs->get($c->id,[]) as $l)
<p><small>{{ \Carbon\Carbon::parse($l->created_at)->timezone('Asia/Ho_Chi_Minh')->format('d/m/Y H:i') }} · {{ name46($l->actor) }}</small><br>{{ labels47()[$l->event] }} {{ $l->note }}</p>
@endforeach
@if(choices47($u,$c))
<form action="/support/{{ $c->id }}" method="post" onsubmit="return confirm('Xác nhận thay đổi trạng thái yêu cầu?')">@csrf<input type="hidden" name="expected" value="{{ $c->state }}"><select name="action" required><option value="">Chọn thao tác</option>@foreach(choices47($u,$c) as $op)<option value="{{ $op }}">{{ labels47()[$op] }}</option>@endforeach</select><textarea name="note" required minlength="4" maxlength="800" placeholder="Ghi chú cho các bên"></textarea><button>Cập nhật</button></form>
@endif
</article>
@empty<p>Chưa có yêu cầu.</p>@endforelse
<nav>@if($cases->previousPageUrl())<a href="{{ $cases->previousPageUrl() }}">Trước</a>@endif @if($cases->nextPageUrl())<a href="{{ $cases->nextPageUrl() }}">Tiếp</a>@endif</nav></main></body></html>
V47
cat > /tmp/tools47.js <<'JS47'
let stamp47='';
function tool47(host,kind,id,op,title){const el=document.createElement('button');el.type='button';el.textContent=title;el.style.cssText='font-size:12px;padding:4px 7px;min-height:28px;margin:4px 4px 0 0;background:transparent;color:inherit;border:1px solid currentColor';host.append(el);el.onclick=async()=>{if(!confirm(title+'?'))return;el.disabled=true;try{const res=await fetch('/chat-tools/'+kind+'/'+id,{method:'POST',headers:{Accept:'application/json','X-W03-Account':kind==='room'?t.dataset.me:log.dataset.me,'X-CSRF-TOKEN':f.querySelector('[name="_token"]').value},body:new URLSearchParams({op})});if(res.status!==204)throw Error();if(kind==='person')location.reload();else await load()}catch{alert('Chưa cập nhật được. Hãy kiểm tra phiên đăng nhập.')}finally{el.disabled=false}}}
function actions47(node,m,kind,me){if(m.hidden)return;const host=document.createElement('footer');host.style.cssText='background:transparent;padding:0;margin:0;color:inherit';node.append(host);tool47(host,kind,m.id,'hide','Xóa phía tôi');if(m.sender==me&&m.body!=='Tin nhắn đã thu hồi')tool47(host,kind,m.id,'recall','Thu hồi')}
JS47
php <<'E47'
<?php
function fix47($file,$a,$b){$s=str_replace($a,$b,file_get_contents($file),$n);if(!$n)throw new Exception('Missing '.$file.' '.$a);file_put_contents($file,$s);}
$d='resources/views/';$a=$d.'account.blade.php';$s='routes/social25.php';$r='routes/rooms19.php';$js='public/dm25.js';$room='public/room19.js';
fix47($a,'<h2>Đơn theo gian hàng</h2>',<<<'STATS'
<h2>Đơn theo gian hàng</h2><p><a href="/support">Hỗ trợ · Khiếu nại và trả hàng</a></p>
@if(in_array($account->role,['admin','vendor']))
<details><summary>Giá trị hàng đã giao theo ngày đặt (giờ Việt Nam)</summary>
<?php $dates47=DB::table('orders')->whereIn('id',$orders->pluck('order_id'))->pluck('created_at','id');$refund47=DB::table('cases47')->where('state','received')->whereIn('sub',$orders->pluck('id'))->pluck('sub'); ?>
@forelse($orders->where('status','delivered')->whereNotIn('id',$refund47)->groupBy(fn($x)=>\Carbon\Carbon::parse($dates47[$x->order_id])->timezone('Asia/Ho_Chi_Minh')->format('Y-m-d'))->sortKeysDesc() as $day=>$list)
<p>{{ $day }} · {{ $list->count() }} đơn · {{ number_format($list->sum(fn($x)=>$x->subtotal-$x->discount),0,',','.') }} ₫</p>
@empty<p>Chưa có đơn đã giao.</p>@endforelse
<small>Không gồm phí giao và đơn người mua đã xác nhận nhận lại tiền.</small></details>
@endif
STATS);
fix47($a,'<div class="line" id="order-',<<<'RET'
@if($account->role==='buyer' && $order->status==='delivered')
@if(DB::table('cases47')->where('sub',$order->id)->exists())
<a href="/support">Theo dõi trả hàng</a>
@else
<details><summary>Yêu cầu trả hàng và hoàn tiền</summary><form method="post" action="/support">@csrf<input name="sub" type="hidden" value="{{ $order->id }}"><textarea name="reason" required minlength="8" maxlength="1500" placeholder="Mô tả lý do trả hàng"></textarea><button>Gửi yêu cầu</button></form></details>
@endif
@endif
<div class="line" id="order-
RET);
fix47($d.'hlinbox.blade.php','<h2>Hoạt động của bạn</h2>','<h2>Hoạt động của bạn</h2><p><a href="/support">Hỗ trợ, báo cáo vi phạm và trả hàng</a></p>');
fix47($s,"DB::table('dm25')->insert(",'allow47($me,$id);'."DB::table('dm25')->insert(");
fix47($s,'response()->json($rows)','response()->json(redact47($rows,$me,"dm"))');
fix47($r,"DB::table('class_lines')->insert(",'allow47($data["account"]->id,$data["peer"]);'."DB::table('class_lines')->insert(");
fix47($r,'$names=names41($lines','redact47($lines,$data["account"]->id,"room");$names=names41($lines');
foreach(glob('routes/*.php') as $file)if(str_contains(file_get_contents($file),"DB::table('exchange_notes')->insert("))fix47($file,"DB::table('exchange_notes')->insert(",'allow47($u->id,$to);'."DB::table('exchange_notes')->insert(");
fix47($d.'social25.blade.php','<div id="log25"','<span id="block47" data-peer="{{ $id }}" data-active="{{ DB::table(\'flags47\')->where(flag47($me,\'person\',$id))->exists()?1:0 }}"></span><div id="log25"');
$tools=file_get_contents('/tmp/tools47.js');
fix47($js,'async function load()', $tools.<<<'DM'
const block47=document.querySelector('#block47');if(block47){let on=block47.dataset.active==='1';tool47(block47,'person',block47.dataset.peer,on?'unblock':'block',on?'Bỏ chặn':'Chặn tin riêng')}
async function load()
DM);
fix47($room,'async function load()',$tools.'async function load()');
fix47($js,'if(last===id)return;', 'const sig=JSON.stringify(a);if(stamp47===sig)return;stamp47=sig;');
fix47($room,'if(id===latest)return;', 'const sig=JSON.stringify(data.lines);if(stamp47===sig)return;stamp47=sig;');
fix47($js,'log.append(d)','actions47(d,m,"dm",log.dataset.me);log.append(d)');
fix47($room,'log.append(div)','actions47(div,m,"room",t.dataset.me);log.append(div)');
fix47('public/session37.js','dm25.js?v=40','dm25.js?v=47');
fix47($d.'social25.blade.php','session37.js?v=40','session37.js?v=47');
foreach(glob($d.'*.blade.php') as $file)if(str_contains(file_get_contents($file),'room19.js?v=41'))fix47($file,'room19.js?v=41','room19.js?v=47');
fix47('routes/accounts.php','$myPosts=DB::table(',<<<'CHECK47'
if(DB::table('orders as o')->join('shop_orders as s','s.order_id','=','o.id')->where('o.account_id',$id)->whereNotIn('s.status',['delivered','cancelled'])->exists())$fail('Vui lòng hoàn tất hoặc hủy các đơn đang xử lý trước khi xóa tài khoản.');
if($a->role!=='admin' && cases47($a)->whereNotIn('state',['received','resolved','reject'])->exists())$fail('Vui lòng xử lý yêu cầu hỗ trợ đang mở trước khi xóa tài khoản.');
$myPosts=DB::table(
CHECK47);
fix47('routes/guard46.php',"return compact('likes','notes','deals','classes');",<<<'EVENT47'
$tickets=\Illuminate\Support\Facades\Schema::hasTable('cases47')?cases47($a)->orderByDesc('id')->limit(50)->pluck('state','id')->all():[];
return compact('likes','notes','deals','classes','tickets');
EVENT47);
fix47('routes/guard46.php',"if(!\$events['notes']", "if(empty(\$events['tickets'])&&!\$events['notes']");
E47
for f in routes/*.php database/migrations/*47_support.php;do php -l "$f";done
php artisan view:cache
for f in storage/framework/views/*.php;do php -l "$f" >/dev/null;done
php artisan view:clear
WORK47

RUN <<'ISOLATE48'
set -eu
cat >> routes/social25.php <<'MAIL48'

function mailReady48(){return config('mail.default')==='smtp'&&config('mail.mailers.smtp.host')&&config('mail.from.address')&&env('W03_RECOVERY_MAIL',false);}
Route::post('/recover/email',function(Request $r){
 abort_unless(mailReady48(),503);$email=$r->validate(['email'=>'required|email|max:190'])['email'];
 $a=DB::table('accounts')->where('active',1)->where('email',$email)->first();
 if($a&&\Illuminate\Support\Facades\Cache::add('mail48:wait:'.$a->id,1,90)){
 $code=bin2hex(random_bytes(16));$key='mail48:'.$a->id;
 try{\Illuminate\Support\Facades\Cache::put($key,hash_hmac('sha256',$code,$a->password),600);
 \Illuminate\Support\Facades\Mail::raw("Mã khôi phục Học Liệu của bạn là $code. Mã có hiệu lực 10 phút. Không chia sẻ mã. Nếu không yêu cầu, hãy bỏ qua email này.",fn($m)=>$m->to($a->email)->subject('Khôi phục tài khoản Học Liệu'));
 }catch(\Throwable $e){\Illuminate\Support\Facades\Cache::forget($key);logger()->warning('W03 recovery mail unavailable');}}
 return redirect('/recover')->with('mail48','Nếu địa chỉ hợp lệ, hãy kiểm tra email và nhập mã trong 10 phút.');
})->middleware('throttle:3,1');
MAIL48
php <<'EDIT48'
<?php
function set48($f,$a,$b){$s=str_replace($a,$b,file_get_contents($f),$n);if(!$n)throw new Exception('Missing '.$a);file_put_contents($f,$s);}
set48('routes/social25.php',<<<'OLD48'
if(!$c?->recovery||!hash_equals($c->recovery,hash('sha256',strtolower(trim($r->code)))))return false;
OLD48,<<<'NEW48'
$code=strtolower(trim($r->code));$key='mail48:'.$a->id;
$saved=$c?->recovery&&hash_equals($c->recovery,hash('sha256',$code));
if(!$saved&&(!mailReady48()||!hash_equals((string)\Illuminate\Support\Facades\Cache::get($key,''),hash_hmac('sha256',$code,$a->password))))return false;
\Illuminate\Support\Facades\Cache::forget($key);
NEW48);
set48('routes/social25.php',"DB::table('cards25')->where('id',\$a->id)->update(['epoch'=>\$c->epoch+1,'recovery'=>null]);", "DB::table('cards25')->updateOrInsert(['id'=>\$a->id],['epoch'=>(\$c?->epoch??0)+1,'recovery'=>null]);");
set48('resources/views/social25.blade.php','<h2>Quên mật khẩu?</h2>',<<<'FORM48'
<h2>Quên mật khẩu?</h2>
@if(mailReady48())
<form method="post" action="/recover/email">@csrf<label>Email đã đăng ký<input type="email" name="email" maxlength="190" required></label><button>Gửi mã qua email</button></form>
@if(session('mail48'))<p role="status">{{ session('mail48') }}</p>@endif
<p>Nhập mã trong email hoặc mã khôi phục đã lưu.</p>
@endif
FORM48);
foreach(glob('routes/*.php') as $f){
 $i=0;$text=preg_replace_callback("~'throttle:([0-9]+),1'~",function($m)use(&$i,$f){
 $key='limit48_'.basename($f,'.php').'_'.(++$i);
 return "'throttle:".$m[1].",1,".$key.":'";
 },file_get_contents($f));file_put_contents($f,$text);
}
EDIT48
for f in routes/*.php;do php -l "$f";done
php artisan view:cache
for f in storage/framework/views/*.php;do php -l "$f" >/dev/null;done
php artisan view:clear
ISOLATE48

RUN <<'NAME49'
set -eu
php <<'EDIT49'
<?php
function change49($file,$a,$b){$s=str_replace($a,$b,file_get_contents($file),$n);if($n!==1)throw new Exception($a);file_put_contents($file,$s);}
$r='routes/bank44.php';$v='resources/views/bank44.blade.php';
$fn=<<<'CLEAN49'
function cleanHolder49(string $name):string{
 $name=preg_replace('/[\x{200B}-\x{200D}\x{FEFF}\x{2060}]/u','',$name)??'';
 return trim(preg_replace('/[\p{Z}\s]+/u',' ',$name)??'');
}
CLEAN49;
eval($fn);
if(cleanHolder49("  NGUYỄN\u{00A0}VĂN\u{200B}   A ")!=='NGUYỄN VĂN A')throw new Exception('Unicode');
$x="Route::post('/vendor/bank',function(Request \$r){";
change49($r,$x,$fn."\n".$x."\n".' if(is_string($r->input("holder")))$r->merge(["holder"=>cleanHolder49($r->input("holder"))]);');
change49($r,"['number.confirmed'=>",<<<'MSG49'
['holder.regex'=>'Tên chủ tài khoản có ký tự không hợp lệ. Hãy nhập lại họ tên như trên ứng dụng ngân hàng, ví dụ NGUYEN VAN A. Không nhập email hoặc tên đăng nhập.','holder.required'=>'Hãy nhập tên chủ tài khoản.','holder.min'=>'Tên chủ tài khoản cần ít nhất 2 ký tự.','holder.max'=>'Tên chủ tài khoản dài tối đa 80 ký tự.','bin.required'=>'Vui lòng chọn ngân hàng.','number.confirmed'=>
MSG49);
foreach(['number','holder'] as $key)change49($v,"value=\"{{ \$d['$key']??'' }}\"","value=\"{{ old('$key',\$d['$key']??'') }}\"");
change49($v,"@selected((\$d['bin']??'')==(string)\$bin)","@selected(old('bin',\$d['bin']??'')==(string)\$bin)");
change49($v,'@checked($bank?->enabled)',"@checked(session()->hasOldInput('bin')?old('enable'): (isset(\$preview)?request()->boolean('enable'):\$bank?->enabled))");
change49($v,'<form action="/vendor/bank"','<form id="bank49" action="/vendor/bank"');
change49($v,'name="holder"','name="holder" autocomplete="off" minlength="2"');
change49($v,'</body>',<<<'CLIENT49'
<script>
(()=>{const f=document.getElementById('bank49'),h=f.elements.holder;
h.addEventListener('input',()=>h.setCustomValidity(''));
f.addEventListener('submit',e=>{if(e.submitter?.name==='disable')return;
h.value=h.value.replace(/[\u200B-\u200D\uFEFF\u2060]/gu,'').replace(/\s+/gu,' ').trim();
if(!/^[\p{L}\p{M}0-9 .&'-]{2,80}$/u.test(h.value)){e.preventDefault();h.setCustomValidity('Nhập đúng tên chủ tài khoản như trên ứng dụng ngân hàng, ví dụ NGUYEN VAN A. Không dùng email hoặc tên đăng nhập.');h.reportValidity();}})})();
</script></body>
CLIENT49);
EDIT49
php -l routes/bank44.php
php artisan view:cache
for f in storage/framework/views/*.php;do php -l "$f" >/dev/null;done
php artisan view:clear
NAME49

RUN <<'SHOP50'
set -eu
cat > resources/views/stock50.blade.php <<'STOCK50'
<section class="panel w50" id="stock50">
<div class="cap50"><div><small>QUẢN LÝ GIAN HÀNG</small><h2>Kho học liệu</h2></div><a href="/vendor/bank">Thiết lập VietQR ↗</a></div>
<div class="nums50"><div>Sản phẩm<b>{{ $variants->unique('product_id')->count() }}</b></div><div>Phiên bản (SKU)<b>{{ $variants->count() }}</b></div><div>Tổng tồn kho<b>{{ $variants->sum('stock') }}</b></div></div>
<div class="tools50"><input type="search" aria-label="Tìm trong kho" placeholder="Tìm tên sách, học phần, mã SKU…"><select aria-label="Lọc tồn kho"><option value="">Tất cả phiên bản</option><option value="low">Sắp hết (1–3)</option><option value="out">Hết hàng</option><option value="off">Sản phẩm ẩn</option></select></div>
<p hidden class="none50" role="status">Không tìm thấy học liệu phù hợp.</p>
@foreach($variants->groupBy('product_id') as $group50)
@php($v=$group50->first())
<details class="tile50 book50" data-off="{{ $v->visible?0:1 }}" data-key="{{ $v->course }} {{ $v->name }}" @if($loop->first) open @endif>
<summary>
@if(isset($v->cover)&&$v->cover>=0&&$v->cover<9)
<span class="cover50" style="background:url('/textbooks.png') {{ [71,471,878][$v->cover%3]/934*100 }}% {{ [21,425,830][intdiv($v->cover,3)]/854*100 }}% / 391.875% 313.5% no-repeat"></span>
@else
<span class="cover50">{{ mb_strtoupper(mb_substr($v->name,0,1)) }}</span>
@endif
<span class="name50"><b>{{ $v->name }}</b><small>{{ $v->course }} · {{ $group50->count() }} phiên bản{{ !$v->visible?' · Đã ẩn':'' }}</small></span>
<span class="tag50 {{ $group50->sum('stock')<1?'out':'' }}">Còn {{ $group50->sum('stock') }}</span><i></i></summary>
@foreach($group50 as $variant)
<form class="sku50" method="post" action="/vendor/stock/{{ $variant->id }}" data-level="{{ $variant->stock<1?'out':($variant->stock<=3?'low':'ok') }}">@csrf
<div><b>{{ $variant->label }}</b> · Còn {{ $variant->stock }}<small>{{ $variant->sku }}</small></div>
<label>Giá (₫)<input type="number" name="price" value="{{ $variant->price }}" min="1000" max="10000000" required></label>
<label>Nhập thêm<input type="number" name="restock" value="0" min="0" max="10000" required></label>
<button>Lưu SKU</button></form>
@endforeach
<details class="extra50"><summary>Sửa thông tin hoặc thêm phiên bản</summary>
<form action="/product/{{ $v->product_id }}" method="post">@csrf
<label>Tên học liệu<input name="name" required value="{{ $v->name }}"></label><label>Học phần<input name="course" required value="{{ $v->course }}"></label>
<label>Trạng thái<select name="visible"><option value="1">Hiển thị</option><option value="0" @selected(!$v->visible)>Ẩn</option></select></label><button>Lưu sản phẩm</button></form>
<form action="/sku/{{ $v->product_id }}" method="post">@csrf<label>Phiên bản<input name="label" required placeholder="Tên phiên bản"></label><label>Giá (₫)<input type="number" required min="1000" name="price"></label><label>Tồn kho<input type="number" required min="0" name="stock"></label><button>Thêm SKU</button></form>
</details></details>
@endforeach
</section>
STOCK50
cat > resources/views/filters50.blade.php <<'FILTER50'
<div class="tools50"><input type="search" aria-label="Tìm đơn hàng" placeholder="Tìm mã đơn, sản phẩm, người nhận…"><select aria-label="Lọc trạng thái"><option value="">Tất cả trạng thái</option>@foreach($statuses as $key50=>$text50)<option value="{{ $key50 }}">{{ $text50 }}</option>@endforeach</select></div>
<p class="none50" role="status" hidden>Không có đơn hàng phù hợp.</p>
FILTER50
php <<'EDIT50'
<?php
$f='resources/views/account.blade.php';$s=str_replace("\r\n","\n",file_get_contents($f));
function sub50($a,$b){global $s;$s=str_replace($a,$b,$s,$n);if($n!==1)throw new Exception('Missing '.$a);}
function part50($a,$b,$c){global $s;$i=strpos($s,$a);if($i===false||($j=strpos($s,$b,$i))===false)throw new Exception('Missing '.$a.' or '.$b);$s=substr($s,0,$i).$c."\n".substr($s,$j);}
part50('<section class="panel"><p><a href="/vendor/bank">','</section>',"@include('stock50')");
sub50("@include('stock50')\n</section>","@include('stock50')");
part50('<section class="panel"><h2>Đơn theo gian hàng</h2>',"@if(in_array(\$account->role,['admin','vendor']))",<<<'TOP50'
<section class="panel w50" id="sales50"><div class="cap50"><div><small>{{ $account->role==='buyer'?'LỊCH SỬ MUA HÀNG':'QUẢN LÝ ĐƠN HÀNG' }}</small><h2>{{ $account->role==='buyer'?'Đơn của tôi':'Đơn theo gian hàng' }}</h2></div><a href="/support">Hỗ trợ và trả hàng ↗</a></div>
TOP50);
part50('<p id="order-total33"', '@forelse ($orders as $order)',<<<'NUM50'
<div class="nums50" id="order-total33" data-read40="orders" data-stamp="{{ \App\Seen40::stamp($orders) }}"><div>Đơn con<b>{{ $orders->count() }}</b></div><div>Chờ đóng gói<b>{{ $orders->whereIn('status',['paid','placed_demo'])->count() }}</b></div><div>Tiền hàng đã giao<b>{{ number_format($orders->where('status','delivered')->sum(fn($x)=>$x->subtotal-$x->discount),0,',','.') }} ₫</b></div></div>
@endif
@if(in_array($account->role,['vendor','admin']))
<details class="month50"><summary>Thống kê theo tháng đặt hàng</summary>
@foreach($orders->where('status','delivered')->groupBy(fn($x)=>\Carbon\Carbon::parse($dates47[$x->order_id])->timezone('Asia/Ho_Chi_Minh')->format('m/Y').' · '.$x->shop_name) as $label=>$group)
<p>{{ $label }} · {{ number_format($group->sum(fn($g)=>$g->subtotal-$g->discount),0,',','.') }} ₫</p>
@endforeach
</details>
@endif
@include('filters50')
<?php $details31=DB::table('order_items as i')->leftJoin('variants as v','v.id','=','i.variant_id')->leftJoin('products as p','p.id','=','v.product_id')->whereIn('i.shop_order_id',$orders->pluck('id'))->select('i.*','p.cover')->orderBy('i.id')->get()->groupBy('shop_order_id'); ?>
NUM50);
part50('<hr><p>Đơn tổng #',"@include('order31'",<<<'CARD50'
<article class="tile50 sale50" data-status="{{ $order->status }}"><div class="head50"><div><b>Đơn #{{ $order->id }}</b> · {{ $order->shop_name }}<small>Đơn tổng #{{ $parent->id }} · {{ strtoupper($parent->payment) }} · {{ \Carbon\Carbon::parse($parent->created_at)->timezone('Asia/Ho_Chi_Minh')->format('H:i d/m/Y') }}</small></div><span class="tag50 {{ $order->status }}">{{ $statuses[$order->status]??$order->status }}</span></div>
@if($parent->delivery)<details class="ship50"><summary>Thông tin giao hàng</summary>{{ $parent->delivery }}</details>@endif
CARD50);
part50('<div class="line" id="order-',"@if (\$account->role === 'vendor' && in_array(\$order->status",<<<'SUM50'
<div class="line sum50" id="order-{{ $order->id }}"><div><small>Phí giao {{ number_format($order->shipping,0,',','.') }} ₫{{ $order->discount?' · Giảm '.number_format($order->discount,0,',','.').' ₫':'' }}</small><b>Tổng cộng {{ number_format($order->subtotal+$order->shipping-$order->discount,0,',','.') }} ₫</b></div>
SUM50);
sub50('@empty <p>Chưa có đơn.</p>','</article>'."\n".'@empty <p>Chưa có đơn.</p>');
sub50('/vendor33.js?v=40','/vendor33.js?v=50');
sub50('</head>','<link rel="stylesheet" href="/shop50.css"><script defer src="/shop50.js"></script></head>');file_put_contents($f,$s);
$f='public/vendor33.js';$s=file_get_contents($f);sub50('row.replaceWith(fresh);',"row.closest('.sale50').replaceWith(fresh.closest('.sale50')); document.dispatchEvent(new Event('refresh50'));");sub50('window.scrollBy({top:fresh','if(!fresh.closest(".sale50").hidden)window.scrollBy({top:fresh');file_put_contents($f,$s);
EDIT50
cat > public/shop50.css <<'CSS50'
.w50{--sea:var(--accent,#007681);--line50:color-mix(in srgb,currentColor 15%,transparent);--soft50:color-mix(in srgb,#12b7af 8%,transparent);container-type:inline-size;overflow-wrap:anywhere;min-width:0;padding:clamp(14px,3vw,30px)!important}.w50 [hidden]{display:none!important}.w50 .cap50,.head50,.w50 .sum50{display:flex;align-items:center;justify-content:space-between;gap:12px;flex-wrap:wrap}.w50 .cap50{margin-bottom:18px}.w50 .cap50 h2{font-size:clamp(23px,4cqw,32px);margin:3px 0;letter-spacing:-.035em}.w50 .cap50 small{font-size:11px;font-weight:800;letter-spacing:.14em}.w50 .cap50 a,.w50 .sale50>a{display:inline-flex;border-radius:12px;background:var(--soft50);padding:10px 14px;font-weight:650;font-size:14px;text-decoration:none;border:1px solid #149a9938}.w50 .cap50 a:hover,.w50 .sale50>a:hover{background:#21b9ac35}.w50 .nums50{display:grid;grid-template-columns:1fr 1fr 1.4fr;gap:10px;margin:16px 0}.nums50>div{padding:16px;border:1px solid var(--line50);border-radius:15px;background:var(--soft50);font-size:14px}.nums50>div:last-child{background:linear-gradient(115deg,#075064,#007775);color:white;border:0}.nums50 b{display:block;font-size:clamp(19px,3.4cqw,27px);margin-top:5px;font-variant-numeric:tabular-nums}.tools50{display:grid;grid-template-columns:minmax(0,1fr) minmax(155px,32%);gap:10px;margin:18px 0 14px}.w50 input,.w50 select{min-width:0;width:100%!important;max-width:100%;height:44px;font-size:15px;padding:8px 11px;border-radius:11px}.w50 .tile50{display:block;border:1px solid var(--line50);border-radius:18px;margin:12px 0;padding:0;background:color-mix(in srgb,var(--surface,#95c9cd) 14%,transparent);box-shadow:0 4px 14px #07394206}.w50 summary{cursor:pointer}.w50>details:not(.book50),.w50 .ship50,.extra50{font-size:14px;padding:8px 0}.w50 .book50>summary{display:flex;align-items:center;gap:14px;list-style:none;padding:15px}.book50>summary::-webkit-details-marker{display:none}.book50>summary:hover,.book50[open]>summary{background:var(--soft50);border-radius:17px}.book50>summary>i{width:9px;height:9px;border:solid currentColor;border-width:0 2px 2px 0;transform:rotate(45deg);margin:0 6px 4px 2px}.book50[open]>summary>i{transform:rotate(225deg);margin-bottom:0}.cover50{width:48px;height:62px;flex:none;border-radius:5px;display:grid;place-items:center;background:#075064;color:white;font-size:24px}.name50{flex:1;min-width:0}.w50 .tile50 small{display:block;opacity:.77;font-size:13px;line-height:1.5;margin-top:4px}.w50 .tag50{display:inline-flex;font-weight:700;align-items:center;font-size:13px;gap:7px;padding:6px 11px;border-radius:99px;background:#17ae8520;white-space:nowrap}.tag50:before{content:'';width:7px;height:7px;border-radius:50%;background:#12ad81}.tag50:is(.out,.cancelled){background:#ed66701d}.tag50:is(.out,.cancelled):before{background:#e55b68}.tag50:is(.placed_demo,.pending){background:#f9ab1926}.tag50:is(.placed_demo,.pending):before{background:#df9000}.tag50:is(.packing,.shipped){background:#5996f624}.tag50:is(.packing,.shipped):before{background:#528fec}.book50 .sku50,.extra50 form{display:grid;grid-template-columns:minmax(0,1fr) minmax(100px,22%) minmax(90px,18%) auto;gap:12px;align-items:end;padding:15px;margin:0;border-top:1px solid var(--line50)}.sku50>div{align-self:center;font-size:15px}.sku50:not([data-level=ok])>div{border-left:3px solid #eb9951;padding-left:9px}.book50 label{display:grid;gap:6px;font-size:13px;min-width:0}.w50 button{font-size:14px;min-height:44px;padding:9px 15px}.extra50 summary{padding:6px 15px}.w50 .sale50{padding:18px}.w50 .head50{font-size:16px;margin-bottom:8px}.w50 .sum50{padding:14px 0 0;margin:12px 0 0;border-top:1px solid var(--line50);scroll-margin-top:140px}.w50 .sum50 b{display:block;font-size:18px;margin-top:4px}.w50 .sum50 form{margin:0}.w50 .sale50:has(:target){outline:2px solid #13b3a6}.w50 .ship50{margin:6px 0}.w50 .ship50[open] summary{margin-bottom:8px}.w50 .none50{text-align:center;padding:22px}.w50 .sale50>div:has(>span[role=img]){font-size:15px}.w50 .sale50 span[role=img]{width:60px!important;height:76px!important}
@container(max-width:580px){.book50 .sku50,.extra50 form{grid-template-columns:1fr 1fr;gap:9px}.sku50>div,.sku50>button{grid-column:1/-1}.w50 .book50>summary{gap:9px;padding:11px}.w50 .name50{font-size:15px}.cover50{width:38px;height:50px}.w50 .tag50{font-size:12px;padding:5px 8px}.w50 .nums50{grid-template-columns:1fr 1fr}.nums50>div{padding:12px}.nums50>div:last-child{grid-column:1/-1}.tools50{grid-template-columns:1fr}.w50 .sale50{padding:13px}.w50 .sum50 form,.w50 .sum50 button{width:100%}.w50 .sale50 span[role=img]{width:48px!important;height:62px!important}}
CSS50
cat > public/shop50.js <<'JS50'
(()=>{const norm=x=>x.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g,'').replaceAll('đ','d').trim();for(const page of document.querySelectorAll('.w50')){
const q=page.querySelector('.tools50 input'),sel=page.querySelector('.tools50 select'),stock=page.id==='stock50';if(!q||!sel)continue;
function filter(){const query=norm(q.value),mode=sel.value;let count=0;for(const el of page.querySelectorAll('.tile50')){
if(stock){let any=false;for(const row of el.querySelectorAll('.sku50')){const match=norm(el.dataset.key+' '+row.querySelector('div').textContent).includes(query)&&(!mode||(mode==='off'?el.dataset.off==='1':row.dataset.level===mode));row.hidden=!match;any ||=match}el.hidden=!any;if(any&&(query||mode))el.open=true}
else el.hidden=!!((mode&&el.dataset.status!==mode)||!norm(el.textContent).includes(query));if(!el.hidden)count++}
page.querySelector('.none50').hidden=count>0||(!query&&!mode)}
q.addEventListener('input',filter);sel.addEventListener('change',filter);document.addEventListener('refresh50',filter);filter();
}})();
JS50
php artisan view:cache
for f in storage/framework/views/*.php;do php -l "$f" >/dev/null;done
php artisan view:clear
SHOP50

RUN <<'OPS51'
set -eu
cat > database/migrations/2026_12_19_000051_shipping.php <<'M51'
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\Schema;
return new class extends Migration {
 public function up():void{
 if(!Schema::hasTable('shipping51'))Schema::create('shipping51',function($t){$t->unsignedBigInteger('sub')->primary();$t->string('carrier',80);$t->string('tracking',64);$t->dateTime('sent');});
 }
 public function down():void{Schema::dropIfExists('shipping51');}
};
M51
php <<'P51'
<?php
function change51($file,$before,$after){$s=str_replace($before,$after,file_get_contents($file),$n);if(!$n)throw new Exception('Missing '.$file.' '.$before);file_put_contents($file,$s);}
$a='resources/views/account.blade.php';$m='resources/views/market.blade.php';$s='resources/views/support47.blade.php';$r='routes/support47.php';$v='routes/accounts.php';
change51('routes/web.php','in:cod,vnpay,vietqr','in:cod,vietqr');
change51($m,'<option value="vnpay">VNPay Sandbox</option>','');
change51('routes/marketplace.php','abort_unless($o && vnpReady(),404);',"return redirect('/orders')->with('notice','Đã đóng thanh toán thử nghiệm.');");
change51($m,"@if(\$order->payment==='vnpay' &&", "@if(false && ");
change51($a,"@if(\$account->role==='buyer' && \$order->status==='pending' && \$parent->payment==='vnpay')", "@if(false)");
change51($v,'$changed = $next &&',<<<'SHIP'
    $parcel=null;
    if($next==='shipped' && $request->input('expected')==='packing'){
      $parcel=$request->validate(['carrier'=>'required|string|min:2|max:80','tracking'=>['required','string','regex:/^[A-Za-z0-9][A-Za-z0-9_.\/-]{1,63}$/D']],['carrier.*'=>'Nhập tên đơn vị vận chuyển (2–80 ký tự).','tracking.*'=>'Kiểm tra mã vận đơn, không dùng khoảng trắng.']);
    }
    $changed=DB::transaction(function()use($parcel,$next,$request,$order,$vendor,$id){
    $ok = $next &&
SHIP);
change51($v,'$message = $changed ?',<<<'SHIP'
    if($ok && $parcel)DB::table('shipping51')->insert(['sub'=>$id,'sent'=>now()]+$parcel);
    return $ok;
    });
    $message = $changed ?
SHIP);
change51($a,'@forelse ($orders as $order)',<<<'LOAD'
<?php $parcels51=DB::table('shipping51')->whereIn('sub',$orders->pluck('id'))->get()->keyBy('sub'); ?>
@forelse ($orders as $order)
LOAD);
change51($a,'@if($parent->delivery)',<<<'INFO'
@if($parcel51=$parcels51->get($order->id))
<p class="track51"><strong>{{ $parcel51->carrier }}</strong> · Mã vận đơn <b>{{ $parcel51->tracking }}</b><br><small>Tra cứu trực tiếp với đơn vị vận chuyển. Trạng thái do gian hàng cập nhật.</small></p>
@endif
<button type="button" class="print51" onclick="slip51(this)">In phiếu đơn hàng</button>
@if($parent->delivery)
INFO);
change51($a,'<input type="hidden" name="expected" value="{{ $order->status }}">',<<<'FIELDS'
<input type="hidden" name="expected" value="{{ $order->status }}">
@if($order->status==='packing')
<div class="fields51"><small>Gian hàng tự liên hệ đơn vị vận chuyển. Chỉ xác nhận khi đã bàn giao hàng.</small>
<label>Đơn vị vận chuyển<input required minlength="2" maxlength="80" name="carrier" placeholder="Ví dụ GHN"></label>
<label>Mã vận đơn<input required name="tracking" maxlength="64" pattern="[A-Za-z0-9][A-Za-z0-9_.\/\-]{1,63}" placeholder="Mã do đơn vị vận chuyển cấp"></label></div>
@endif
FIELDS);
change51($r,"'expected'=>'required|string'",<<<'RULE'
'expected'=>'required|string','proof'=>['exclude_unless:action,sent','required','string','regex:/^[A-Za-z0-9][A-Za-z0-9._\/-]{3,79}$/D'],'verified'=>'exclude_unless:action,sent|required|accepted'
RULE);
change51($r,"log47(\$u,\$id,\$d['action'],\$d['note']);",<<<'NOTE'
log47($u,$id,$d['action'],($d['action']==='sent'?'Mã giao dịch hoàn tiền '.$d['proof'].' · ':'').$d['note']);
NOTE);
change51($s,'<textarea name="note"',<<<'REF'
@if(in_array('sent',choices47($u,$c)))
<p>Đối chiếu giao dịch gốc trên ứng dụng ngân hàng và hoàn tiền thủ công về đúng tài khoản đã chuyển. Với COD hoặc khi thiếu thông tin, liên hệ riêng người mua để xác minh trước khi hoàn. Không đăng số tài khoản vào ghi chú.</p>
<label>Mã giao dịch hoàn tiền trên biên lai<input name="proof" required maxlength="80" pattern="[A-Za-z0-9][A-Za-z0-9_.\/\-]{3,79}"></label>
<label><input style="width:auto;min-height:0" type="checkbox" name="verified" value="1" required> Tôi đã đối chiếu người nhận, số tiền và chuyển hoàn thành công.</label>
@endif
<textarea name="note"
REF);
change51($a,"->where('status','delivered')->sum(","->where('status','delivered')->whereNotIn('id',\$refund47)->sum(");
change51($a,'<details class="month50">',"@include('report51')\n<details class=\"month50\">");
change51($a,"->where('status','delivered')->groupBy(","->where('status','delivered')->whereNotIn('id',\$refund47)->groupBy(");
change51($a,'/vendor33.js?v=50','/vendor33.js?v=51');
change51('public/vendor33.js','if(!res.ok)throw Error();result=',"if(res.status===422){const err=await res.json();inform(Object.values(err.errors||{})[0]?.[0]||err.message);return}if(!res.ok)throw Error();result=");
change51('public/vendor33.js','const total=doc.getElementById',"for(const key of ['.report51','.month50','#sales50>details:first-of-type']){const el=doc.querySelector(key),prev=document.querySelector(key);if(el&&prev){el.open=prev.open;prev.replaceWith(el)}}const total=doc.getElementById");
change51($a,'</head>','<script defer src="/ops51.js"></script><link rel="stylesheet" href="/ops51.css"></head>');
P51
cat > resources/views/report51.blade.php <<'REPORT'
<?php
$rows51=$orders->where('status','delivered')->whereNotIn('id',$refund47)->map(fn($o)=>[\Carbon\Carbon::parse($dates47[$o->order_id])->timezone('Asia/Ho_Chi_Minh')->format('Y-m-d'),(int)$o->id,$o->shop_name,(int)$o->subtotal,(int)$o->discount,(int)($o->subtotal-$o->discount)])->values();
$chart51=$rows51->groupBy(fn($row)=>substr($row[0],0,7))->map(fn($rows)=>$rows->sum(5))->sortKeysDesc();
?>
<details class="report51"><summary>Doanh thu theo tháng · Xuất Excel</summary>
<p>Tiền hàng đã giao theo tháng đặt hàng (giờ Việt Nam), sau giảm giá. Không gồm phí giao và đơn đã xác nhận nhận lại tiền.</p>
@forelse($chart51 as $month=>$amount)
<div class="bar51"><span>{{ $month }}</span><progress value="{{ $amount }}" max="{{ max(1,$chart51->max()) }}"></progress><b>{{ number_format($amount,0,',','.') }} ₫</b></div>
@empty<p>Chưa có đơn đủ điều kiện ghi nhận doanh thu.</p>@endforelse
<button type="button" data-rows="{{ json_encode($rows51) }}" onclick="excel51(this)">Xuất Excel · {{ $rows51->count() }} đơn</button></details>
REPORT
cat > public/ops51.css <<'CSS'
.report51,.track51,.fields51{padding:14px;border-radius:14px;background:var(--soft50);margin:12px 0}.report51 summary{font-weight:650;cursor:pointer}.bar51{display:flex;align-items:center;gap:10px;flex-wrap:wrap;margin:12px 0}.bar51 progress{flex:1;min-width:48px;accent-color:var(--sea)}.sale50 .print51{font-size:14px;background:transparent;color:var(--sea);padding:7px 0;text-decoration:underline;text-underline-offset:4px}.sale50 .sum50:has(.fields51){display:grid;grid-template-columns:1fr}.sum50 form:has(.fields51),.fields51,.fields51 label{display:grid!important;gap:8px;min-width:0;width:100%;box-sizing:border-box}.fields51 input{width:100%}.fields51 small{font-weight:400}#slip51{display:none}
@media print{body:has(#slip51)>*:not(#slip51){display:none!important}body:has(#slip51),#slip51,#slip51 *{background:white!important;color:black!important;box-shadow:none!important;overflow-wrap:anywhere}#slip51{display:block!important;font:15px/1.6 sans-serif}#slip51 small,#slip51 b{display:block}#slip51>div{break-inside:avoid}#slip51 span[role=img]{display:none}}
CSS
cat > public/ops51.js <<'JS'
function slip51(btn){
 const card=btn.closest('.sale50'),sheet=document.createElement('section');sheet.id='slip51';sheet.append(Object.assign(document.createElement('h2'),{textContent:'Học Liệu · Phiếu đơn hàng'}));
 for(const el of card.querySelectorAll(':scope > .head50,:scope > .ship50,:scope > .track51,:scope > div[style],.sum50 > div:first-child')){const copy=el.cloneNode(true);if(copy.tagName==='DETAILS')copy.open=true;sheet.append(copy)}
 document.body.append(sheet);try{window.print()}finally{sheet.remove()}
}
function excel51(btn){
 const rows=[['Ngày đặt','Mã đơn con','Gian hàng','Tiền hàng','Giảm giá','Doanh thu (VND)'],...JSON.parse(btn.dataset.rows)];
 const xml=x=>String(x).replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;');
 const book='<?xml version="1.0" encoding="UTF-8"?><?mso-application progid="Excel.Sheet"?><Workbook xmlns="urn:schemas-microsoft-com:office:spreadsheet" xmlns:ss="urn:schemas-microsoft-com:office:spreadsheet"><Worksheet ss:Name="Doanh thu"><Table><Column ss:Width="105" ss:Span="1"/><Column ss:Width="200"/><Column ss:Width="115" ss:Span="2"/>'+rows.map(row=>'<Row>'+row.map(x=>'<Cell><Data ss:Type="'+(typeof x==='number'?'Number':'String')+'">'+xml(x)+'</Data></Cell>').join('')+'</Row>').join('')+'</Table></Worksheet></Workbook>';
 const a=document.createElement('a');a.href=URL.createObjectURL(new Blob([book],{type:'application/vnd.ms-excel'}));a.download='HocLieu-DoanhThu.xml';a.click();setTimeout(()=>URL.revokeObjectURL(a.href),60000)
}
JS
for f in routes/*.php database/migrations/*51_shipping.php; do php -l "$f";done
php artisan view:cache
for f in storage/framework/views/*.php;do php -l "$f" >/dev/null;done
php artisan view:clear
OPS51

RUN <<'PAY52'
set -eu
cat >> routes/bank44.php <<'R52'

function can52($o){
 if(!$o||$o->payment!=='vnpay'||!$o->created_at||now()->lt(\Carbon\Carbon::parse($o->created_at)->addMinutes(30))||$o->paid_at||($o->transaction_ref??null))return false;
 $rows=DB::table('shop_orders')->where('order_id',$o->id)->get();
 return $rows->isNotEmpty()&&$rows->every(fn($s)=>$s->status==='pending')&& !DB::table('holds46')->where('parent',$o->id)->exists()&& !DB::table('transfer44')->whereIn('sub',$rows->pluck('id'))->exists()&&DB::table('bank44')->whereIn('shop',$rows->pluck('shop_id'))->where('enabled',1)->count()===$rows->count();
}
Route::post('/orders/{id}/switch-qr',function(Request $r,int $id){
 $buyer=requireRole($r,'buyer');$r->validate(['agree'=>'accepted']);
 $ok=DB::transaction(function()use($buyer,$id,$r){
 $o=DB::table('orders')->where('account_id',$buyer->id)->lockForUpdate()->find($id);abort_unless($o,404);
 if(!can52($o)||(string)$r->input('total')!==(string)$o->total)return false;
 DB::table('orders')->where('id',$id)->update(['payment'=>'vietqr']);
 create44($id);
 DB::table('holds46')->insert(['parent'=>$id,'method'=>'vietqr','deadline'=>now()->addDay()]);return true;
 });return redirect('/orders?pay52='.$id.'#pay52-'.$id)->with('notice',$ok?'Đã tạo VietQR. Kiểm tra người nhận trước khi chuyển tiền.':'Đơn đã thay đổi hoặc shop chưa bật QR. Vui lòng kiểm tra lại.');
})->whereNumber('id')->middleware('throttle:8,1,switch52:');
Route::get('/orders/status52',function(Request $r){
 $u=account($r);abort_unless($u&&(string)$u->id===$r->header('X-W03-Account'),409);
 $ids=$r->validate(['ids'=>'required|array|max:80','ids.*'=>'integer|min:1'])['ids'];
 $q=DB::table('shop_orders as s')->join('orders as o','s.order_id','=','o.id')->leftJoin('holds46 as h','h.parent','=','o.id')->whereIn('s.id',$ids);
 if($u->role==='buyer')$q->where('o.account_id',$u->id);elseif($u->role==='vendor'&&$u->shop_id)$q->where('s.shop_id',$u->shop_id);elseif($u->role!=='admin')abort(403);
 return response()->json($q->get(['s.id','s.status','o.payment','h.deadline'])->mapWithKeys(fn($x)=>[$x->id=>[$x->status,$x->payment,(bool)($x->deadline&&now()->gte($x->deadline))]]))->header('Cache-Control','no-store, private');
});
R52
cat > resources/views/payment52.blade.php <<'VIEW'
<?php
$pid52=$line52->order_id??$order->id;
$o52=DB::table('orders')->find($pid52);
$sub44=$line52->id;
$bill52=DB::table('transfer44')->where('sub',$sub44)->first();
$deadline52=DB::table('holds46')->where('parent',$pid52)->value('deadline');
$late52=$deadline52&&now()->gte($deadline52);
$auto52=$bill52&&DB::table('bank44')->where('shop',$bill52->shop)->whereNotNull('hook')->exists();
?>
<div class="pay52" data-sub="{{ $sub44 }}" data-state="{{ $line52->status }}" data-method="{{ $o52->payment }}" data-account="{{ $account->id }}" data-late="{{ (int)$late52 }}">
@if($o52->payment==='vietqr')
@if($bill52?->confirmed)
<strong>Đã thanh toán · VietQR</strong> · {{ $bill52->source==='sepay'?'SePay tự động xác nhận':'Gian hàng xác nhận' }} · {{ \Carbon\Carbon::parse($bill52->confirmed)->timezone('Asia/Ho_Chi_Minh')->format('H:i d/m/Y') }}
@elseif($line52->status==='pending')
@if(!$bill52)
<p>Không tìm thấy phiếu chuyển khoản. Không chuyển tiền. <a href="/support">Liên hệ hỗ trợ</a></p>
@elseif($account->role==='buyer' && !$late52)
<details id="pay52-{{ $pid52 }}-{{ $sub44 }}" @if(request()->is('cart')||request()->integer('pay52')==$pid52) open @endif>
<summary>Thanh toán ngay · {{ number_format($bill52->amount,0,',','.') }} ₫</summary>
<p>{{ $auto52?'Đã cấu hình SePay. Khi giao dịch khớp, hệ thống tự xác nhận.':'Gian hàng kiểm tra và xác nhận chuyển khoản thủ công.' }}</p>
@include('transfer44',['sub44'=>$sub44])
</details>
@elseif($account->role==='buyer')
<p>QR đã hết hạn. Không chuyển thêm tiền. Liên hệ gian hàng để đối soát mã {{ $bill52->code }}.</p>
@else
<p>{{ $auto52?'Đã cấu hình SePay':'Chờ đối soát thủ công' }} · {{ $bill52->code }}</p>
@include('transfer44',['sub44'=>$sub44])
@endif
@endif
@elseif($o52->payment==='vnpay' && $line52->status==='pending')
<p>Đơn VNPAY thử nghiệm · Cổng đã đóng. Chưa ghi nhận thanh toán.</p>
@if($account->role==='buyer' && can52($o52))
<form method="post" action="/orders/{{ $pid52 }}/switch-qr" onsubmit="return confirm('Chuyển toàn bộ đơn tổng sang VietQR thật? Thao tác này chỉ tạo mã, chưa trừ tiền.')">@csrf
<input type="hidden" name="total" value="{{ $o52->total }}"><input type="hidden" name="agree" value="1">
<button>Chuyển đơn tổng #{{ $pid52 }} sang VietQR · {{ number_format($o52->total,0,',','.') }} ₫</button></form>
<small>Thanh toán thật theo từng shop. Chỉ tiếp tục nếu bạn chưa trả tiền.</small>
@else
<a href="/support">Liên hệ hỗ trợ để kiểm tra đơn</a> · <a href="/">Đặt lại tại cửa hàng</a>
@endif
@elseif($o52->payment==='cod' && $line52->status!=='cancelled')
<small>COD · Thanh toán khi nhận hàng</small>
@endif
@if($line52->status==='pending')
<button type="button" class="check52">Kiểm tra trạng thái</button> <small role="status" class="msg52"></small>
@endif
</div>
VIEW
php <<'EDIT'
<?php
function fix52($f,$a,$b){$s=str_replace($a,$b,file_get_contents($f),$n);if(!$n)throw new Exception('Missing '.$a);file_put_contents($f,$s);}
$d='resources/views/';$t=$d.'transfer44.blade.php';
foreach(['account'=>'order','market'=>'suborder'] as $view=>$line){
 $f=$d.$view.'.blade.php';$parent=$view==='account'?'parent':'order';
 $s=file_get_contents($f);$start=strpos($s,"@if(\${$parent}->payment==='vietqr' && \${$line}->status==='pending')");if($start===false)throw new Exception('Missing '.$view);
 $end=strpos($s,'@endif',$start);if($end===false)throw new Exception('End');
 file_put_contents($f,substr($s,0,$start)."\n@include('payment52',['line52'=>\$$line])\n".substr($s,$end+6));
 fix52($f,'</head>','<script defer src="/pay52.js"></script><link rel="stylesheet" href="/pay52.css"></head>');
}
fix52($t,'<a href="/orders#order-{{ $sub44 }}">Kiểm tra trạng thái</a>','');
fix52($t,'QR chuyển tiền thật. Không xác nhận giao dịch khi thử nghiệm.','Quét mã bằng ứng dụng ngân hàng để chuyển tiền thật. Nếu đã chuyển, chỉ kiểm tra trạng thái.');

fix52($t,'<p>{{ banks44()', '<a download="VietQR-{{ $sub44 }}.png" href="{{ image44($dest44,$bill44->amount,$bill44->code) }}">Tải mã QR</a><p>{{ banks44()');

EDIT
cat > public/pay52.css <<'CSS'
.pay52{overflow-wrap:anywhere;margin:12px 0;max-width:100%;line-height:1.55}.pay52:empty{display:none}.pay52>details>summary,.pay52 button{display:inline-block;cursor:pointer;background:var(--accent);color:var(--button-ink);border-radius:12px;font-weight:700;padding:11px 16px;white-space:normal}.pay52>details[open]>summary:after{content:'  ▴'}.pay52 .check52{margin:8px 4px 0 0;background:transparent;color:var(--accent);border:1px solid var(--accent);font-size:14px;padding:8px 12px}.pay52 .panel{box-sizing:border-box;max-width:100%}.pay52 img{max-width:100%}.pay52 .msg52{display:inline}.pay52 form{flex-wrap:wrap}
CSS
cat > public/pay52.js <<'JS'
(()=>{
let busy=false;
const pending=()=>[...document.querySelectorAll('.pay52[data-state="pending"]')];
async function check(manual){
 if(busy||document.hidden)return;
 const nodes=pending();if(!nodes.length)return;busy=true;
 const say=(n,s)=>{const m=n.querySelector('.msg52');if(m)m.textContent=s};
 try{
 for(let i=0;i<nodes.length;i+=80){const group=nodes.slice(i,i+80),q=new URLSearchParams();for(const n of group){q.append('ids[]',n.dataset.sub);if(manual)say(n,'Đang kiểm tra…')}
 const res=await fetch('/orders/status52?'+q,{cache:'no-store',redirect:'error',headers:{Accept:'application/json','X-W03-Account':group[0].dataset.account},signal:AbortSignal.timeout(12000)});
 if([401,403,409].includes(res.status)){location.reload();return}if(!res.ok)throw Error();const data=await res.json();
 for(const n of group){const x=data[n.dataset.sub];if(!x)throw Error();
 if(x[0]!==n.dataset.state||x[1]!==n.dataset.method||Number(x[2])!==Number(n.dataset.late)){
 n.querySelector('details')?.remove();say(n,'Đơn đã thay đổi. Đang cập nhật…');
 if(location.pathname==='/cart'){location.replace('/orders#order-'+n.dataset.sub);return}
 if(document.querySelector('form input:focus,form textarea:focus,form input:not([type=hidden]):not(:placeholder-shown)[name=tracking]')){say(n,'Trạng thái đã thay đổi. Tải lại trang sau khi nhập xong.');continue}
 location.reload();return}
 say(n,'Chưa ghi nhận thanh toán · '+new Date().toLocaleTimeString('vi-VN')+'. Nếu đã chuyển, đừng chuyển lại.');
 }}
 }catch{for(const n of nodes)say(n,'Chưa kết nối được. Kiểm tra lại trước khi chuyển tiền.')}finally{busy=false}
}
document.addEventListener('click',e=>{if(e.target.closest('.check52'))check(true)});
document.addEventListener('visibilitychange',()=>{if(!document.hidden)check(false)});
window.addEventListener('pageshow',e=>{if(e.persisted)check(false)});
const pay=new URLSearchParams(location.search).get('pay52');if(pay&&/^\d+$/.test(pay))document.querySelector('details[id^="pay52-'+pay+'-"]')?.scrollIntoView();
setInterval(()=>check(false),10000);
})();
JS
php -l routes/bank44.php
php artisan view:cache
for f in storage/framework/views/*.php;do php -l "$f" >/dev/null;done
php artisan view:clear
PAY52

RUN <<'SIGN53'
set -eu
php <<'EDIT53'
<?php
function edit53($f,$a,$b){$s=str_replace($a,$b,file_get_contents($f),$n);if(!$n)throw new Exception('Missing '.$a);file_put_contents($f,$s);}
$r='routes/accounts.php';$v='resources/views/account.blade.php';
$start="Route::post('/register', function (Request \$request) {";
edit53($r,$start,$start.<<<'VALID'

    if(account($request))return redirect('/account')->with('notice','Bạn đang đăng nhập. Hãy đăng xuất trước khi đăng ký tài khoản khác.');
    foreach(['email','username','shop'] as $key)if(is_string($request->input($key)))$request->merge([$key=>trim($request->input($key))]);
    
    if($request->input('role')!=='vendor')$request->merge(['shop'=>null]);
    try {
VALID);
edit53($r,"'shop'=>'required_if:role,vendor|nullable|string|max:80']);",<<<'RULES'
'shop'=>'required_if:role,vendor|nullable|string|max:80','username'=>['required','string','regex:/^[A-Za-z0-9_]{3,30}$/D']], [
 'email.required'=>'Nhập email của bạn.', 'email.email'=>'Địa chỉ email chưa đúng định dạng.', 'email.max'=>'Email tối đa 190 ký tự.', 'email.unique'=>'Email này đã đăng ký. Hãy đăng nhập hoặc chọn Quên mật khẩu.',
 'username.required'=>'Nhập tên đăng nhập.', 'username.regex'=>'Dùng 3–30 chữ cái không dấu, số hoặc dấu gạch dưới. Không dùng email làm tên đăng nhập.',
 'password.required'=>'Nhập mật khẩu.', 'password.min'=>'Mật khẩu cần ít nhất 8 ký tự.', 'password.max'=>'Mật khẩu tối đa 72 ký tự.',
 'role.*'=>'Chọn vai trò hợp lệ.', 'shop.required_if'=>'Người bán cần nhập tên gian hàng.', 'shop.max'=>'Tên gian hàng tối đa 80 ký tự.'
 ]);
 if(strlen($data['password'])>72)throw ValidationException::withMessages(['password'=>'Mật khẩu vượt giới hạn 72 byte. Hãy rút ngắn nếu dùng ký tự có dấu.']);
RULES);
edit53($r,"if (\$data['role'] !== 'buyer') {",<<<'CATCH'
    } catch (ValidationException $ex) {
        if($request->expectsJson())throw $ex;
        return redirect('/account#signup53')->withErrors($ex->errors(),'signup53')->withInput($request->only('username','email','role','shop'));
    } catch (\Illuminate\Database\UniqueConstraintViolationException $ex) {
        return redirect('/account#signup53')->withErrors(['username'=>'Tên đăng nhập hoặc email đã được dùng. Hãy kiểm tra lại.'],'signup53')->withInput($request->only('username','email','role','shop'));
    }
    if ($data['role'] !== 'buyer') {
CATCH);
edit53($r,'Đã gửi đăng ký. Vui lòng chờ quản trị viên duyệt.', 'Đăng ký thành công. Tài khoản người bán hoặc giảng viên cần quản trị viên duyệt trước khi đăng nhập.');
edit53($r,"\$request->session()->put('account_id', \$id);", "\$request->session()->put('account_id', \$id);\n    \$request->session()->flash('notice','Đăng ký thành công. Bạn đã đăng nhập với vai trò người mua.');");
edit53($v,'<section class="panel"><h2>{{ $title }}</h2>',<<<'FORM'
<section class="panel" id="{{ $route==='register'?'signup53':'signin53' }}"><h2>{{ $title }}</h2>
@if($route==='register' && $errors->signup53->any())
<div role="alert" class="notice"><strong>Chưa tạo được tài khoản</strong>
@foreach($errors->signup53->all() as $error53)
<div>{{ $error53 }}</div>
@endforeach
<small>Kiểm tra các mục trên và nhập lại mật khẩu.</small></div>
@endif
FORM);
edit53($v,'name="email" type="email" autocomplete="email" required','name="email" type="email" autocomplete="email" maxlength="190" value="{{ $errors->signup53->any()?old(\'email\'):\'\' }}" required');
edit53($v,'name="password" type="password" minlength="8" maxlength="72" required','name="password" type="password" autocomplete="{{ $route===\'register\'?\'new-password\':\'current-password\' }}" minlength="8" maxlength="72" required');
foreach(['vendor','teacher'] as $role)edit53($v,'<option value="'.$role.'">','<option value="'.$role.'" @selected(old(\'role\')===\''.$role.'\')>');
edit53($v,'name="shop" maxlength="80"','name="shop" maxlength="80" value="{{ old(\'shop\') }}"');
edit53($v,'</body>',<<<'JS'
<script>
(()=>{const f=document.querySelector('#signup53 form');if(!f)return;const {role,shop,username,password}=f.elements;
const help=document.createElement('small');help.setAttribute('role','status');role.closest('label').after(help);
function roleChanged(){const seller=role.value==='vendor';shop.required=seller;shop.disabled=!seller;shop.setCustomValidity('');shop.closest('label').style.display=seller?'grid':'none';help.textContent=role.value==='buyer'?'Tài khoản người mua được dùng ngay sau khi đăng ký.':'Cần quản trị viên duyệt trước khi đăng nhập.'}
role.addEventListener('change',roleChanged);roleChanged();
for(const input of [username,password,shop,f.elements.email]){input.oninput=()=>input.setCustomValidity('');input.oninvalid=()=>{if(input===username)input.setCustomValidity('Nhập 3–30 ký tự gồm chữ không dấu, số hoặc dấu gạch dưới.');if(input===shop)input.setCustomValidity('Hãy nhập tên gian hàng.');if(input===password)input.setCustomValidity('Mật khẩu cần từ 8 đến 72 ký tự.');if(input===f.elements.email)input.setCustomValidity('Hãy nhập địa chỉ email hợp lệ.')}}
username.addEventListener('change',()=>{username.value=username.value.trim();username.setCustomValidity('')});
f.addEventListener('submit',()=>{f.querySelector('button').disabled=true});window.addEventListener('pageshow',()=>{f.querySelector('button').disabled=false;roleChanged()});
})();
</script></body>
JS);
EDIT53
php -l routes/accounts.php
php artisan view:cache
for f in storage/framework/views/*.php;do php -l "$f" >/dev/null;done
php artisan view:clear
SIGN53

RUN <<'REG54'
set -eu
php <<'CHECK54'
<?php
$src=file_get_contents('routes/accounts.php');
$fee=<<<'FEE'
DB::table('shipping_rates')->insert(['shop_id'=>$shop,'region'=>$region,'fee'=>$fee]);
FEE;
$user=<<<'ACCT'
DB::table('accounts')->insertGetId(['shop_id'=>$shop,'username'=>$data['username'],
ACCT;
if(substr_count($src,$user)!==1||!str_contains($src,$fee))throw new Exception('Check account and rate columns in vendor signup');
CHECK54
REG54

RUN <<'REC55'
set -eu
cat > database/migrations/2026_12_20_000055_recovery.php <<'M55'
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\Schema;
return new class extends Migration {
 public function up():void{if(!Schema::hasTable('recovery55'))Schema::create('recovery55',function($t){$t->unsignedBigInteger('account')->primary();$t->string('state',16);$t->string('hash',64)->nullable();$t->dateTime('expires')->nullable();$t->dateTime('requested');$t->unsignedBigInteger('admin')->nullable();});}
};
M55
cat > routes/recovery55.php <<'R55'
<?php
use Illuminate\Http\Request;
use Illuminate\Support\Facades\{DB,Hash,Route,RateLimiter};
Route::post('/recover/request',function(Request $r){
 $d=$r->validate(['email'=>'required|email|max:190']);
 $a=DB::table('accounts')->where('email',trim($d['email']))->where('active',1)->first();
 if($a && RateLimiter::attempt('recover55:'.$a->id,1,function()use($a){
 $existing=DB::table('recovery55')->where('account',$a->id)->first();
 if($existing && $existing->state==='issued' && $existing->expires && now()->lt($existing->expires))return true;
 DB::table('recovery55')->upsert([['account'=>$a->id,'state'=>'pending','hash'=>null,'expires'=>null,'requested'=>now(),'admin'=>null]],['account'],['state','hash','expires','requested','admin']);return true;
 },900)){}
 return redirect('/recover')->with('request55','Nếu email thuộc tài khoản đang hoạt động, yêu cầu đã được ghi nhận. Hãy liên hệ quản trị viên qua kênh quen thuộc để xác minh danh tính.');
})->middleware('throttle:5,1,recovery55:');
Route::get('/admin/recovery',function(Request $r){requireRole($r,'admin');
 $rows=DB::table('recovery55 as r')->join('accounts as a','a.id','=','r.account')->where('a.active',1)->whereIn('r.state',['pending','issued'])->orderByDesc('r.requested')->limit(100)->get(['r.account','r.state','r.requested','r.expires','a.username','a.email']);
 return response()->view('recovery55',compact('rows'))->header('Cache-Control','private, no-store');});
Route::post('/admin/recovery/{id}',function(Request $r,int $id){$admin=requireRole($r,'admin');
 $d=$r->validate(['action'=>'required|in:issue,reject','password'=>'required|string|max:72']);
 abort_unless(Hash::check($d['password'],$admin->password),403);
 if($d['action']==='issue')$r->validate(['verified'=>'accepted']);
 $token=DB::transaction(function()use($id,$admin,$d){
 $a=DB::table('accounts')->where('active',1)->lockForUpdate()->find($id);abort_unless($a&&$a->role!=='admin',403);
 $q=DB::table('recovery55')->where('account',$id)->lockForUpdate()->first();abort_unless($q&&$q->state==='pending',409);
 $token=$d['action']==='issue'?bin2hex(random_bytes(16)):null;
 DB::table('recovery55')->where('account',$id)->update(['state'=>$token?'issued':'rejected','hash'=>$token?hash('sha256',$token):null,'expires'=>$token?now()->addMinutes(15):null,'admin'=>$admin->id]);return $token;
 });
 if($token)return response()->view('recovery55code',compact('token'))->header('Cache-Control','private, no-store');
 return redirect('/admin/recovery')->with('notice','Đã từ chối yêu cầu.');
})->whereNumber('id')->middleware('throttle:15,1,admin55:');
R55
printf "\nrequire __DIR__.'/recovery55.php';\n" >> routes/web.php
cat > resources/views/recovery55.blade.php <<'V55'
<!doctype html><html lang="vi"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><link rel="stylesheet" href="/style.css"><title>Khôi phục tài khoản · Học Liệu</title></head><body><main class="wrap"><a href="/account">← Tài khoản</a><h1>Yêu cầu khôi phục</h1>
@if(session('notice'))<p role="status">{{ session('notice') }}</p>@endif
@if($errors->any())<p role="alert">{{ $errors->first() }}</p>@endif
@forelse($rows as $row)
<section class="panel" style="margin:16px 0"><h2>{{ $row->username }} · {{ $row->state==='pending'?'Chờ xác minh':'Đã cấp mã' }}</h2><p>{{ $row->email }}</p>
@if($row->state==='pending' && $row->account!==account(request())->id)
<form class="add" method="post" action="/admin/recovery/{{ $row->account }}">@csrf
<p>Liên hệ qua kênh đã xác minh độc lập trước khi cấp mã. Tên và email tự khai chưa chứng minh danh tính.</p>
<label><input type="checkbox" name="verified" value="1" style="width:auto"> Đã xác minh danh tính</label>
<label>Mật khẩu admin<input type="password" name="password" autocomplete="current-password" required></label>
<button name="action" value="issue">Cấp mã 15 phút</button><button name="action" value="reject" formnovalidate>Từ chối</button>
</form>@endif</section>
@empty<p>Chưa có yêu cầu.</p>@endforelse</main></body></html>
V55
cat > resources/views/recovery55code.blade.php <<'V55'
<!doctype html><html lang="vi"><head><meta charset="utf-8"><meta name="referrer" content="no-referrer"><link rel="stylesheet" href="/style.css"><title>Mã đặt lại</title></head><body><main class="wrap"><section class="panel"><h1>Mã đặt lại mật khẩu</h1><p>Chỉ hiển thị một lần. Gửi mã qua kênh đã xác minh cho đúng chủ tài khoản. Mã hết hạn sau 15 phút.</p><p><strong>{{ $token }}</strong></p><a href="/admin/recovery">Về danh sách</a></section></main></body></html>
V55
php <<'E55'
<?php
function fix55($f,$a,$b){$s=str_replace($a,$b,file_get_contents($f),$n);if(!$n)throw new Exception('Missing '.$a);file_put_contents($f,$s);}
fix55('routes/social25.php','$saved=$c?->recovery',<<<'RESET'
$admin55=DB::table('recovery55')->where('account',$a->id)->lockForUpdate()->first();
$valid55=$a->role!=='admin' && $admin55 && $admin55->state==='issued' && $admin55->expires && now()->lt($admin55->expires) && $admin55->hash && hash_equals($admin55->hash,hash('sha256',$code));
if($valid55)DB::table('recovery55')->where('account',$a->id)->update(['state'=>'used','hash'=>null,'expires'=>null]);
$saved=$valid55||$c?->recovery
RESET);
fix55('resources/views/account.blade.php','</body>',"@if(isset(\$account) && \$account?->role==='admin')<a href=\"/admin/recovery\" style=\"position:relative;display:block;margin:20px auto;max-width:700px\">Yêu cầu khôi phục tài khoản →</a>@endif</body>");
fix55('resources/views/social25.blade.php','<h2>Quên mật khẩu?</h2>',<<<'FORM'
<h2>Quên mật khẩu?</h2>
<section class="panel"><h3>Gửi yêu cầu đến quản trị viên</h3><form class="edit25" method="post" action="/recover/request">@csrf<label>Email đã đăng ký<input type="email" name="email" required maxlength="190"></label><button>Gửi yêu cầu</button></form>
@if(session('request55'))<p role="status">{{ session('request55') }}</p>@endif</section>
<p>Nhập mã quản trị viên cấp sau khi xác minh, hoặc mã khôi phục bạn đã lưu.</p>
FORM);
E55
php -l routes/recovery55.php
php -l routes/social25.php
php artisan view:cache
for f in storage/framework/views/*.php;do php -l "$f" >/dev/null;done
php artisan view:clear
REC55

RUN <<'APPROVE56'
set -eu
cat > database/migrations/2026_12_20_000056_approval.php <<'M56'
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\Schema;
return new class extends Migration {
 public function up():void{if(!Schema::hasColumn('accounts','approval_state'))Schema::table('accounts',fn($t)=>$t->string('approval_state',16)->nullable());}
};
M56
php <<'E56'
<?php
$f='routes/accounts.php';$s=file_get_contents($f);
function sub56(&$s,$a,$b){$s=str_replace($a,$b,$s,$n);if($n!==1)throw new Exception('Anchor count '.$n.' for '.$a);}
function part56(&$s,$a,$b,$replacement){$i=strpos($s,$a);if($i===false||($j=strpos($s,$b,$i))===false)throw new Exception('Missing '.$a);$s=substr($s,0,$i).$replacement.substr($s,$j);}
sub56($s,"if (\$data['role'] !== 'buyer') {",<<<'REG'
if ($data['role'] !== 'buyer') {
        DB::table('accounts')->where('id',$id)->update(['approval_state'=>'pending']);
REG);
sub56($s,"return redirect('/account')->with('notice', 'Đăng ký thành công. Tài khoản người bán hoặc giảng viên cần quản trị viên duyệt trước khi đăng nhập.');",<<<'REDIR'
return redirect('/registration-status')->with('registered56',true);
REDIR);
$i=strpos($s,"Route::post('/login'");$j=strpos($s,"})->middleware",$i);if($i===false||$j===false)throw new Exception('Login route');
$l=substr($s,$i,$j-$i);
sub56($l,"->where('active', true)->first()", "->where('role','<>','deleted')->first()");
sub56($l,'$request->session()->regenerate();',<<<'LOGIN'
if(!$account->active){
        $message=$account->approval_state==='pending'?'Tài khoản đang chờ quản trị viên duyệt. Vui lòng thử đăng nhập sau khi được duyệt.':'Tài khoản đang bị khóa. Vui lòng liên hệ quản trị viên.';
        throw ValidationException::withMessages(['email'=>$message]);
    }
    $request->session()->regenerate();
LOGIN);
$s=substr($s,0,$i).$l.substr($s,$j);
part56($s,"Route::post('/admin/accounts/{id}'",'function purchasedProducts',<<<'POST'
Route::post('/admin/accounts/{id}', function (Request $request, int $id) {
    requireRole($request,'admin');
    $data=$request->validate(['active'=>'required|boolean']);
    $active=(bool)$data['active'];
    DB::transaction(function()use($id,$active){
        $row=DB::table('accounts')->whereNotIn('role',['admin','deleted'])->lockForUpdate()->find($id);
        abort_unless($row,404);
        DB::table('accounts')->where('id',$id)->update(['active'=>$active,'approval_state'=>$active?'approved':'locked']);
    });
    return redirect('/admin/accounts#account-'.$id)->with('approval56',$active?'Đã duyệt hoặc mở khóa tài khoản.':'Đã khóa tài khoản.');
})->whereNumber('id');

POST);
file_put_contents($f,$s);
$v='resources/views/account.blade.php';$s=file_get_contents($v);
part56($s,'@foreach ($accounts as $row)','</section>',<<<'LINK'
<p><a href="/admin/accounts">Mở danh sách duyệt và quản lý tài khoản →</a></p>
LINK);
file_put_contents($v,$s);
E56
cat > routes/approval56.php <<'R56'
<?php
use Illuminate\Http\Request;
use Illuminate\Support\Facades\{DB,Route};
Route::get('/registration-status',function(Request $r){
 if(!$r->session()->pull('registered56'))return redirect('/account');
 return response()->view('registration56')->header('Cache-Control','private, no-store');
});
Route::get('/admin/accounts',function(Request $r){
 requireRole($r,'admin');
 $rows=DB::table('accounts as a')->leftJoin('shops as s','s.id','=','a.shop_id')
 ->whereNotIn('a.role',['admin','deleted'])->orderByRaw("CASE WHEN a.approval_state = 'pending' THEN 0 ELSE 1 END")
 ->orderByDesc('a.id')->get(['a.id','a.username','a.email','a.role','a.active','a.approval_state','s.name as shop']);
 return response()->view('approval56',compact('rows'))->header('Cache-Control','private, no-store');
});
R56
printf "\nrequire __DIR__.'/approval56.php';\n" >> routes/web.php
cat > resources/views/registration56.blade.php <<'V56'
<!doctype html><html lang="vi"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><script src="/theme.js"></script><link rel="stylesheet" href="/style.css"><title>Đăng ký thành công · Học Liệu</title></head><body><main class="wrap"><section class="panel" style="max-width:620px;margin:8vh auto;padding:clamp(20px,5vw,38px)"><p>HỌC LIỆU · ĐĂNG KÝ</p><h1>Đang chờ duyệt</h1><p role="status">Hệ thống đã nhận đăng ký của bạn. Quản trị viên cần duyệt tài khoản người bán hoặc giảng viên trước khi bạn đăng nhập.</p><p>Sau khi được duyệt, hãy đăng nhập bằng tên đăng nhập hoặc email và mật khẩu đã đăng ký.</p><a href="/account#signin53">Đến trang đăng nhập →</a></section></main></body></html>
V56
cat > resources/views/approval56.blade.php <<'V56'
<!doctype html><html lang="vi"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><script src="/theme.js"></script><link rel="stylesheet" href="/style.css"><title>Quản lý tài khoản · Học Liệu</title>
<style>.approval56{max-width:850px;margin:32px auto;overflow-wrap:anywhere}.approval56 .row56{display:flex;align-items:center;justify-content:space-between;gap:14px;flex-wrap:wrap;padding:16px 0;border-bottom:1px solid #79aeb766;scroll-margin-top:20px}.approval56 small{display:block;opacity:.8}.approval56 .badge56{display:inline-block;border-radius:30px;padding:4px 10px;background:#12867822}.approval56 .pending56{background:#e6a21b33}.approval56 form{margin:0}.approval56 [role=status]{padding:12px;border-radius:12px;background:#12867822}</style></head><body><main class="wrap approval56"><a href="/account">← Trang tài khoản</a><section class="panel" style="margin-top:16px"><h1>Quản lý tài khoản</h1><p>{{ $rows->where('approval_state','pending')->count() }} đăng ký đang chờ duyệt</p>
@if(session('approval56'))<p role="status">{{ session('approval56') }}</p>@endif
@foreach($rows as $row)
@php $pending=$row->approval_state==='pending'; $role=['buyer'=>'Người mua','teacher'=>'Giảng viên','vendor'=>'Người bán'][$row->role]??$row->role; @endphp
<div class="row56" id="account-{{ $row->id }}"><div><strong>{{ $row->username }}</strong><small>{{ $row->email }} · {{ $role }}{{ $row->shop?' · '.$row->shop:'' }}</small><span class="badge56 {{ $pending?'pending56':'' }}">{{ $row->active?'Đang hoạt động':($pending?'Chờ duyệt':'Đang khóa hoặc chưa kích hoạt') }}</span></div>
<form method="post" action="/admin/accounts/{{ $row->id }}">@csrf<button name="active" value="{{ $row->active?0:1 }}">{{ $row->active?'Khóa':($pending?'Duyệt':'Mở khóa') }}</button></form></div>
@endforeach</section></main></body></html>
V56
php -l routes/accounts.php
php -l routes/approval56.php
php -l database/migrations/2026_12_20_000056_approval.php
php artisan view:cache
for f in storage/framework/views/*.php;do php -l "$f" >/dev/null;done
php artisan view:clear
APPROVE56

RUN <<'LEGACY57'
set -eu
php <<'E57'
<?php
$f='resources/views/approval56.blade.php';$s=file_get_contents($f);
function change57(&$s,$a,$b){$s=str_replace($a,$b,$s,$n);if($n!==1)throw new Exception('Missing or repeated anchor '.$a);}
change57($s,"@php \$pending=\$row->approval_state==='pending';", "@php \$legacy=\$row->approval_state===null && !\$row->active && in_array(\$row->role,['teacher','vendor']); \$pending=\$row->approval_state==='pending' || \$legacy;");
change57($s,"(\$pending?'Chờ duyệt':'Đang khóa hoặc chưa kích hoạt')","(\$legacy?'Chưa kích hoạt · cần kiểm tra':(\$pending?'Chờ duyệt':'Đang khóa'))");
change57($s,"(\$pending?'Duyệt':'Mở khóa')","(\$legacy?'Xem xét / duyệt':(\$pending?'Duyệt':'Mở khóa'))");
change57($s,"{{ \$rows->where('approval_state','pending')->count() }} đăng ký đang chờ duyệt", "{{ \$rows->filter(fn(\$r)=>\$r->approval_state==='pending' || (\$r->approval_state===null && !\$r->active && in_array(\$r->role,['teacher','vendor'])))->count() }} tài khoản cần xét duyệt");
file_put_contents($f,$s);
$f='routes/accounts.php';$s=file_get_contents($f);
change57($s,"\$message=\$account->approval_state==='pending'?", "\$message=\$account->approval_state===null && in_array(\$account->role,['teacher','vendor'])?'Tài khoản chưa được kích hoạt. Vui lòng liên hệ quản trị viên để kiểm tra trạng thái duyệt.':(\$account->approval_state==='pending'?");
change57($s,"'Tài khoản đang bị khóa. Vui lòng liên hệ quản trị viên.';", "'Tài khoản đang bị khóa. Vui lòng liên hệ quản trị viên.');");
file_put_contents($f,$s);
E57
php -l routes/accounts.php
php artisan view:cache
for f in storage/framework/views/*.php;do php -l "$f" >/dev/null;done
php artisan view:clear
LEGACY57

RUN <<'DIAG59'
set -eu
cat > database/migrations/2026_12_20_000059_webhook.php <<'M59'
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\Schema;
return new class extends Migration {
 public function up():void{if(!Schema::hasTable('webhook59'))Schema::create('webhook59',function($t){$t->unsignedBigInteger('shop')->primary();$t->string('result',32);$t->timestamp('seen');});}
 public function down():void{Schema::dropIfExists('webhook59');}
};
M59
php <<'E59'
<?php
$f='routes/bank44.php';$s=file_get_contents($f);
$i=strpos($s,"Route::post('/sepay/credit/{shop}'");
if($i===false)throw new Exception('Webhook route missing');
$tail=strpos($s,"})->whereNumber('shop')->withoutMiddleware",$i);
if($tail===false||($j=strpos($s,"\n",$tail))===false)throw new Exception('Webhook ending missing');
$route=<<<'R59'
function event59($shop,$result){
 DB::table('webhook59')->upsert([['shop'=>$shop,'result'=>$result,'seen'=>now()]],['shop'],['result','seen']);
}
Route::post('/sepay/credit/{shop}',function(Request $r,int $shop){
 $bank=DB::table('bank44')->where('shop',$shop)->first();
 $auth=(string)$r->header('Authorization','');
 abort_unless($bank && $bank->hook && preg_match('/^Apikey\s+([A-Za-z0-9._-]+)$/iD',$auth,$key) && hash_equals($bank->hook,hash('sha256',$key[1])),403);
 $ack=fn()=>response()->json(['success'=>true],201);
 $skip=function($reason)use($shop,$ack){event59($shop,$reason);return $ack();};
 $invalid=function($reason)use($shop){event59($shop,$reason);return response()->json(['success'=>false],422);};
 if($r->input('transferType')!=='in')return $skip('not_incoming');
 $content=$r->input('content');
 if(!is_string($content)||!preg_match('/(?<![A-Z0-9])W03[A-F0-9]{12}(?![A-Z0-9])/',strtoupper($content),$m))return $skip('missing_code');
 $bill=DB::table('transfer44')->where('shop',$shop)->where('code',$m[0])->first();
 if(!$bill)return $skip('unknown_code');
 $dest=vault44()->decrypt($bill->details);
 if(!is_scalar($r->input('accountNumber'))||(string)$r->input('accountNumber')!==$dest['number'])return $invalid('wrong_account');
 if(!is_scalar($r->input('transferAmount'))||(string)$r->input('transferAmount')!==(string)$bill->amount)return $invalid('wrong_amount');
 if(!is_scalar($r->input('id'))||!preg_match('/^[1-9][0-9]{0,19}$/D',(string)$r->input('id')))return $invalid('invalid_id');
 if($bill->confirmed)return $skip('already_paid');
 $ext='sepay:'.$shop.':'.$r->input('id');
 if(DB::table('transfer44')->where('external',$ext)->exists())return $invalid('duplicate_id');
 try{
  DB::transaction(fn()=>receive44($bill->sub,$shop,'sepay',$ext));
  event59($shop,'confirmed');
 }catch(\Throwable $e){
  event59($shop,'processing_error');
  return response()->json(['success'=>false],503);
 }
 return $ack();
})->whereNumber('shop')->withoutMiddleware([Illuminate\Foundation\Http\Middleware\ValidateCsrfToken::class])->middleware('throttle:90,1,sepay59:');
R59;
$s=substr($s,0,$i).$route.substr($s,$j);file_put_contents($f,$s);
$f='resources/views/bank44.blade.php';$s=file_get_contents($f);
$ui=<<<'V59'
@php
$event59=DB::table('webhook59')->where('shop',$shop->id)->first();
$labels59=['not_incoming'=>'Sự kiện không phải tiền vào','missing_code'=>'Nội dung thiếu mã W03','unknown_code'=>'Không tìm thấy mã đơn của gian hàng','wrong_account'=>'Tài khoản nhận không khớp','wrong_amount'=>'Số tiền không khớp','invalid_id'=>'Thiếu ID giao dịch hợp lệ','duplicate_id'=>'ID giao dịch đã được sử dụng','already_paid'=>'Đơn đã được xác nhận trước đó','confirmed'=>'Đã tự động xác nhận','processing_error'=>'Lỗi xử lý, cần kiểm tra lại'];
@endphp
<section class="panel" style="margin:16px 0"><h2>Chẩn đoán SePay</h2>
@if($event59)<p>Webhook đã xác thực gần nhất · {{ \Carbon\Carbon::parse($event59->seen)->timezone('Asia/Ho_Chi_Minh')->format('H:i d/m/Y') }}</p><p role="status">{{ $labels59[$event59->result]??'Chưa rõ kết quả' }}</p>
@else<p>Chưa ghi nhận webhook có khóa hợp lệ kể từ khi bật chẩn đoán.</p>@endif
<p>Kiểm tra Lịch sử gửi trên SePay, URL, tài khoản nhận và API Key. Nếu đã chuyển tiền, đối chiếu giao dịch và mã đơn trước khi xác nhận thủ công. Không chuyển lại.</p></section>
V59;
$s=str_replace('</body>',$ui.'</body>',$s,$n);if($n!==1)throw new Exception('Bank view missing');file_put_contents($f,$s);
E59
php -l routes/bank44.php
php -l database/migrations/2026_12_20_000059_webhook.php
php artisan view:cache
for f in storage/framework/views/*.php;do php -l "$f" >/dev/null;done
php artisan view:clear
DIAG59

RUN <<'AUTH61'
set -eu
cat > /etc/apache2/conf-available/w03-authorization.conf <<'AP61'
SetEnvIfNoCase Authorization "^(.+)$" HTTP_AUTHORIZATION=$1
<Directory /var/www/html/public>
    CGIPassAuth On
</Directory>
AP61
a2enmod setenvif
a2enconf w03-authorization
apache2ctl configtest
php <<'E61'
<?php
$f='public/.htaccess';$s=file_get_contents($f);
$rules=<<<'RULES'
RewriteEngine On
RewriteCond %{HTTP:Authorization} .
RewriteRule .* - [E=HTTP_AUTHORIZATION:%{HTTP:Authorization}]
RULES;
$s=str_replace('RewriteEngine On',$rules,$s,$n);if($n!==1)throw new Exception('Apache rewrite anchor');file_put_contents($f,$s);
$f='routes/bank44.php';$s=file_get_contents($f);
$i=strpos($s,' abort_unless($bank && $bank->hook && preg_match(');
if($i===false||($j=strpos($s,"\n",$i))===false)throw new Exception('Webhook auth anchor');
$auth=<<<'AUTH'
 if(trim($auth)==='')return response()->json(['success'=>false,'reason'=>'missing_authorization'],403);
 if(!$bank || !$bank->hook || !preg_match('/^Apikey\s+([A-Za-z0-9._-]+)$/iD',$auth,$key) || !hash_equals($bank->hook,hash('sha256',$key[1])))return response()->json(['success'=>false,'reason'=>'invalid_credentials'],403);
AUTH;
$s=substr($s,0,$i).$auth.substr($s,$j);file_put_contents($f,$s);
E61
php -l routes/bank44.php
AUTH61

RUN <<'CSRF62'
set -eu
php <<'E62'
<?php
$f='resources/views/account.blade.php';$s=file_get_contents($f);
$s=str_replace('@csrf','<input type="hidden" name="_token" value="{{ csrf_token() }}">',$s,$n);
if($n<1)throw new Exception('No CSRF directives in account view');
file_put_contents($f,$s);
E62
php <<'VERIFY62'
<?php
require 'vendor/autoload.php';$app=require 'bootstrap/app.php';
$app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();
$s=$app['blade.compiler']->compileString(file_get_contents('resources/views/account.blade.php'));
if(str_contains($s,'@csrf') || !str_contains($s,'name="_token"'))throw new Exception('CSRF compilation failed');
VERIFY62
php artisan view:cache
for f in storage/framework/views/*.php;do php -l "$f" >/dev/null;done
php artisan view:clear
CSRF62

# Cart, search and price synchronization fixes
RUN echo 'H4sIAAAAAAAC/+08224bSXbzzK8od+Rt9g7Fiy62hyIp27I8VsaXgaSZSUIRRLO7KPao2d3uC2WurYckD/sQBLvGYhFs8pAZGHlIdgfYZBMMYD0sEBn7H8oX5BNyTl36xhYlz3icBMueMdSsrjp16pxT51an+7i+ujy0ntV0z6tt6X64F+ohrXoj74N3d9XhurG2xv7Clf97c2U1vuftjZXVlZsfkPoH7+GKglD3YfoP/jiv1ibwuuToYxp4ukHJHc/bKJWigJId247GlgPicLAXeZ7rhwf3dUM3aXBw7+5Gvsvnum2Zemi5Tup2+5lBPbwBkEPoZxPD1oOAxIJWel4icHnRwLYMYrhOEJKHO4929kmbrNRhVOop8CmEP8PIMRAk8Sn0NyyblnXf16dkyQCoWpOwX2wgB46XNSTla7wDjAsj3yHd3kb8eGliBdbApjDrvbvNZqjDfVmd6L6lO2FA9IBMVG2586VrOWXV810zMnizp1ZUr2qZ8KcN/yZV8bAPTVoMHq/lzvGI+gDVq4rJ1EroR1QTD3YA8oRBYvj3j+g0KHOMoYtnR8aR6AA/x7pXHjrlJcvU2p2y5YQa3i53dNsua8myxEo5wKFlh9TnICsERz8NpxUOwnL6rFNZwqpIinAcyY9+RKygDw/ZKPYbbzp1eddqB9QeNpuMeRVyZ3f3zp/37+883N/e7X+2t92/+2T/gcDsZC5XJ9QP4G+apxXo5FvOIVny6SE8Ax7zhhyTjwKQUbnAvSe7+/3Hnz3a3t3ZSpFk6dB3Iy8ARoPCK2+NqHHkRmGzyeQSKPg0ckMqYcj5UsMDR/eCkRsCgLQADV2f6saIlCV8kI0l6Oe1O7xFS+HJAFkhHQc5KAWQuirrqPYYRLzPQ+LyC5DY066UWjUHN5m028NpOacnyx1gNol/eL5lUPmbw3saATQrnKq9HMST7IIkZdLgkQISmlhOMLI8D3in9ioCnxTYk7zojvRgVIYx+sr6DbVCvgxcp08dwzVpuSu4U5FCEmMAkP9078nj/v6D3Sdf9OFme3f3ya6WFb9aDbSQbVOTWE5gmZSEI0oMIQ8k9HUn0LlEHo9AxxBGGeCrYxK5BNhYlNiucUTN6iUibQ2n8yQ6+S3EH0R84lpmTsBhYzLJzSuIhIB8B0C3CzdAgX5T0zoINRACgDbXN6l/d8ra4Ceu9L7rf+aBbqdlaDikYbmLD3uZHQI8D354RZroS4GtaQWhBRQvJ+rSqyIyfY5+Tjem0JP87PuwsCw15PgKX5YWa3HON2gXKiKHYky6FAKF9EthxGwUCnyfwp6zgzLXqFIhcsGR81USUckrhHDku8ekwAg3m8dWOHpEg0A/pAGwDiGq7Y76sXV++jMycs9ff2uQQ+vsa/Lm5dkrAATy+ubl+ekvrSr5PLKIffZvIKNH0Puvx7hFiH3++msL7v7w2/PTfzDI0cjC/q+/Dcno7CvnsJqRjJMraH+2AVFfoKxXCLuRCuiCPSGE632Y7ljetDnWHLhGQQqhcxACx9ks6F4hFkPLD2Z5Hi/hxYtktaRFGtmGDkmZ2PwjCQPmx1m/v0w8OD/9W4PYwOufRlwczl//Myiq0fnr3wv2SokJzk9fEhtl4BU0TtgNqNDz0184IBLuBbJziEL39hIS8e2TUabihyCHRUH7bTLR8enYndA5PqHoQa6128SJbBvdmWuxfu3TZ6BUAtlLWJp3sOEeJXsEKHT27/DHAPoAXVy4vZAyEmvDjZgnFq9XYwsQzdzLBfng6zCt4RAXU87Q5+JewpimgL8rBTNPqYTnr19ZsT7Ri3VH1j9KMOS+kQm+FnNOs9iyLQbOqxONwQ4bzGnGdWNbYOi27gufFtq4j9yfiLYKER7s53ce7ty7s7/d33m8r5E20HoICpoWuWJvT5y9zPYR4jCCXx7Q4/SnWUIUOF6AKCg/7mTB/cbM6qVTzxCXEs/0B46EtjoshEROQIX0dKEzTIrxGJjUiG7kpuR6iOvqOGJg4HKYJtDQP80gN+Pqsb7SRTspfbC43st1nMr/7FHdN0b79Fn4bhNAl+R/Gus31/L5n/XG2iL/87+X/0knaxKpyGZr8pYZrUccxuh2RC+K0yH0eqj7+oTa4OAZdmSCBt+bjoeuM1UD8tj1x6A9f0J94rn2FFSyDSEYddAZhAEBKCp9ols2OnrVtBsIM4KWOUjGN5uOvC/z55Xs4/tPdh/1t3LumISUKHmhoFR1Y3Y6D/zxvk89G2hXVmvdA+/5X5wcBL0PaxHEqypRK5IYZHMzA0JAHQ/6QKTQtd1j6peBXGOBAbj46mf795dvqVfKm3h6CKbLuRoH5Iquq1Wc3BehBrP/cvKueg2t07VruI7r7PY63vbZbR+sUhWar4IaqBabuR/UnyaRruHa0Rgcyk3ZAOiPi318xhZ8zLjC/DQwXymc2VD2UFUlvzbS8rbFJiNMzFnYDioPQv/BlBiYBPCDDRIFIHGW40H0D0Km28f6NCADcKnMlJSxNQjnf1c/LitiGeThzifbZJNs723d+XSbAOkUoCDHUHKGY9nT/m/ZOKn/LQfYZtvvOPN/Ff2/Av+v5/R/Y3WlvtD/70//wxa5g7uU6EOQUpYLY7EPbswv6qtkEFm2CVuXekGV3Afty7rwVtidOmxyxxi5PgTw4LvToFpKpemZclxvxKoJVDpN9MDQd8fJr9AVKkBs/yVMJeGA/iEN++iQUgcjMmwSO4l1gfGxGhYgARYmBTHWwcBI9Ga6hDWwmKmhCY/docdkF1qtMY1d9rKy/cyDYB40hetQuUTL4UtoctwlOE0RMzBsQY3ksEVcoMdJQhnD9aZpsswlBAtjcES537+3s9vvV9WaWk2Wqs1fyJbuOG7IpsTeCsdExlJdNTHyakWNj2dE2hnVpibRVdBTZE2oK5RK7jcAFh3VsXXosxgoqK3UV270Gyv9xkd93OHrjX7AJmRZTBwHs0K8pA/0gNbealxqvolFj4MahhGg0ahtBtWBrZtUgPdp4Ea+QYPavH4ALkUV7LPewBQOZn/hroge3OoJEnwZAEXyLQC0tHRMByCnqu9GIeAAv9h8G6Vkf2AXMLBLI/tTCBFR7qWklHcpWJ6AZTTYTYXIowuQbnEHQRzY51arpX565+NttfQ94JRS+RHWb7ljBWUesWbSAUuubaK0kDZJugYQ46LQiRQnHwbmMJMmNmyqO2LoAeieg1joms3kZE/Cz/toclrcwgmomUOWIpRgZ8YopYZuXD5yaLPTCBzbh80EEoH+0KPz01+FPAc2SufM0nmdEaa9HNig56d/w9Mgb16ygN8gA8yMHMGDn1ky8VOQEUOOarOygsx+8vCeyvUgz14EGV5MeCKCgjA/RccNnSf0nF9wPfNirD9r3qqDhB9ZjpnpYDnNj62zr10S+me/cUaV/ZE+RkRfv3IrPDlonJ/+U5ycYPqJjr1wWpaI4JS9rLgYsMdt9zBJn4qELM+QAjVt64hyh7OaAYO+Zuw5wZL52h9vf3G1tYt5+z8sDZgcJ5q02RSer5gdlhWvN1FjKIbxShM8exgvICIAG5ZZwHzlYo426nV0QBWVPuMGuT+/axF04Khk6IFAUDD0YMm2kL6Ch6EVYvpbsA45l+nPOadUGIUUcsCIVEAlDhVoFOPsuUGeUgnk1MpSpCpeSepgIAscc/Lg+FI/hOnR/nyY4Ml+d9XU9L12AfIYf8i+nBIgDQfOW83J7MMFjg4sAR4voZMacj8HoJTRrVF20ZRAfAFQIfTkKg1hLVHHnNtVHl4p6JOEXPsxtSpmkaEvSxIyYEkwPMfJYH4D4QaOjC3Qm84hbtol0dRme3b3yWf723tqqQj7OZZKqhFGsou2uTz7BlnHx5ZPTdjDIT2k/guey2/Kk6EKO/mJD7eLRoxh+9fZJlmpx3uc5VFFtpVzPXfgnsnH8h7JEfpGgWUd6WBaB9E0a1nzNpFnW1mitTFb4gFoA+qGpOQmgGuDBrXMqvonwOtEdcZZ2bey2AUI66aJCLPVfiiWm8oe45asp0encs2zmWbWjaLEPZ+3cJ5hLsgqy4Vdbu8TU19MOUmtExg5wBNbPK0rkNVaMHWM7y2wMRvV5DAjI4rscAbtYfK8+uPLhbWSABZ7PTukaeoOaKSKC1Gcj+D5oUDO9jHAAlYs/kaxyyaO5a4iUgly2e2Ba+9VCOgNlA7+SODV08hmZkfJdtKUNnIu/+PDFnG6lVAlhsd+93pXEA4wfFYIfqB0AdU3PweHzjh//Y1HHPANvgm5IyfPwGeliWlACDRmA0VmsIJoALobFXe9IvRzVejQavIMFTPWtGDs/jncQ2SKq4CnOk8I+nRiuVEAQf2x74aUBekGj3xZ2IMJVZdkix+qpSXRJ1hvFBokGcDIbjJqWhro5i6AYMOUblz40O4c8DIgFRNszM3DJk72uKlXSVhyIIti1CHlneFvT4EpDl33kjkuB4LKCJMFuCAd7HA5tWBQEPEqYmWcuBOFS0+PgfsERWQ702nMM754SmW2/ES4B0o1DU7iM88A78nKpIwkiLxFyiKflC5dlZKh7oQJGOwr3lZRc4yUTBQetPSivhOMlMcFD+d7XHyMlkyc8f/k0sa6f0RD1ipXlysBkn65mlR2oH9wwGs9hHKDSVOOLNroJfPKDmKMKzqH33ly3O+p/MTIdvQJaCC+wEx24nkcF9G2ks998MxEnPVQZCKtfVmmrZ3Os3UVBNM+UJ4eKBhtCO1bBq9fw994dEPN+GdSTAUtSi8xAzGcOPrJwUuiogzcXHMKfvIE5mFpt3mJOZGXS8tNjl7Sg88klBjSylMlvk1CEkXNyeEV4OXIl/xMRToaDxUYU2eAciFIgcSwYQ5Hl/R2EiKot1Ml0lyfzzyVamtzueO7GPKRJZ1FDvAEXDsWILx4AQPF/RWChRACTFsPZW41GzaAtKUtoa5VFY7lAUfzwGl5nY8TU0vevNSxlMQ/P30JhrdV8zoHzm1UwfBHnDRyR0Tk/VQAoaRNKoZac6UktfcuJf9synFkw+SZdCPfsYwhM+ZGZI3jHE/LtCb8SLatsHyk0tk/P/01ef4cfKDxgPr9IZ5thmVZCxYsd8a86g39FA1oqOJ/4JGQkxPyX3/161YNQHaSdMqnuztb22rpNmAG5GB1bNRkxjYFktewYf34JC4+n4iys05d04rwvI0ykgDUMKlCvJF19i8OGZy/fuXwpJiBCTSH/Oe3BWtKRssq5ZnlMFaTB6kCtdtgcqyhWCZbXezf5aistlyPF+vi8WdbAQSSkjoI+U5OFHLbtALU2GZSsifL7Topl5sx7NP9nSePgWeXQ0VDtsxWxJ4Xs7JwzXMxIrclxTKsxHL9NCktE3ZrGicN5IEhf5lOZLYnI+4tRFpyfqzbNjeDiqCN2goM3/JCYtIh9UngG22lJhLrmCXvtGq8Q+dCQKj9Uiixd5ZE1loYdjWTxY2L/ZfCkRVcVN0v8EO+bT3Y3vpEvaAgn4U+SamZLEstKAKbV3NmpUr3pvGpzXco101XD84rF7s4m5Cu3ZIIzS01uxo9S4yKOV5dri6JygvuQSrkUQRoDiPwh+JYA8s11NJFnVr87D6cerCRRpZpUkch3DCzjL0ol1ZSezFPlbjUmkd9EHN2xW2708BYU4aVIprFYDZeNm7ITglxvDRRL8OwNhEx+a5rJ7EzEGIQTSHyll4Xaoh2UdL7LeEUJ8YT0mSSBCJFHFg/oc0bayoHVpQgKEqs9bKoF+evY5qkXGEZhORcYblSpqAKKumZTXri48E0RthZUr1z8EtG5PvUyabQBDVEJo+JzgXPhCxdLftWIKL4LolEoTIHjMzyqjzZo2qVDLpxXixmvxYfNSzKIv/o6j/f5tD9Xdd/3lzL13/eWFu5saj/eX/1P/gyb/bwcuYF33uiPOPgUSwpye3Gd3hjON9lDwz6WGdeA0u+YtjIK1ABHXDkAxJPRzKFqKl3Q8rFBYSpsC1OtqApE4fOuQM6eCJO8pi3x2wHOHzcfyl8vYCj3myO9IBXGpb5KICdSg9pRa6iHMotlByG4VUIlmIJVHUIyy9n4Cx3pBEua3MdtsT0ccDJ60ldbvj4mnqzL/sZo8g5ujvdMcsr9Xr6mGMJvNVAw2pJIrG9gDJZ5xmHMXLCjVaEWNoeQx9hi0X2q5vNCubza3zAc4HIiTbzxkRBSUWRAJnusfMWIlTJS05KYIrk5EIxyUnJ5TJh+q4nQGTHzq7zZL45l/pf1CzxiicIx95f/Wd9pTFT/7lSX19f6P/3cZXLGml3mLDyzy+w2LsNW8GA4NUJq+BLbtsUb5k64PkzPP1cb/DIgmlAHJWuvOawHDx3uhRWyA44ODA+Ln4POzWWlV7vMe3lgiuNE3ZnY8FeGgzP8uHr6NVqFQdkgdyxbdA36Ah3WdTIUy+9CleRqtZLIFmOFVq6zU7EWMUg+wIDEm5Y5QXz2DfRI5YfTsv4VpWwZWJU4I5puTysWFpqKCtiExN0LXzv6iQNy6dDiJ1HZalQJIVQ7WApgpgrOWpHomuM9FUeBkOna6J/0itf7ScBD6IwdHGI7JAnPO+QFKkhMN6micFVmZViUFLz4rrY2pAVumluT4CxDyF6pA5GR4wVYI/FijlJi7tysLm+EuPNggFBNBhbCJwyaWdYC8ohm2gVj0thxD061CMb39FNCA8MERakViO7dHlIQzAEAfUhcFqGKAwMJ6yVZ4cck4RuqNuBqKQeAQauPwVg+Jc5L/g6wSyCHiZ5Ru5xjGKK2Y6O33fwqM+ygo5B2UZyIEKnwd3pPshuGXyZiXXI4Ktat54qNIGlYXwXYBXzixcIa7OK4s5flxjoxhEmG491H+w+UAKCX46lT21XNzkh2K4WFiUhS0ka1lTTiVZexI//H+M/Yf+TfOz7s//1m7Pv/62sLuK/923/i00ts5JSDRNuG7s8rypSfmh00bxug39c5h3yGoyJFdYksqdVw3YDdrZZHbgmuK2beSNTFWdWqdpi1pJ9uYvD5iECltxpybTyoTh/iWeWZx9PWHsQa0o+ieiNHwHgt4kpgzbZBIFwQMOqQChx81lDFcO1LX50iPX+lx51qeTDQsjQrOKpVvzKoHDo+U+xnDmWkZNFUFCEUbHOTtS03P9zXor4off/+vpa/vtvayvri++/vZcLj2Yzxxry1QZNa3nyDI43KQSP/dsKOuxRoHSePyfFI8nJCR6+89PXEjv85ccoWokf7Y1pOHLNtoJRs0JiL55nrBU5q6iKhw5R6Bru2LNpCNO7w6E48inNOfMZRNP0UY880mGHNC1bH1AbfUssjWFzdj4ZRWRyfvqv+AEc3W3VWBfoKvSZZcZdxQTyVwFyuVNfnn9X0ieyfDB4YHFyvvPm52dfkcfnr//DOWzVOIA8IFaueQEcXsqpdR4fumdfWaQQWo0PhFVxR72zlS5a9EZn34jFi8etGnKrU2IH6/NZF9fEKoxUqSBxHvtSlQKS2Z0Fc0QIxqWaBy7KBawiE4DEqk1TTGPVDnLzFRxf8w/SZaiPpVNAmtEqbmr5qTZesMY2MzxIg5r9NF269l6WE2TK6+MT5l52ZttyaG5LPg2nBYUSnVbg6Q4JwinqILDLnq1Pm0ObPtvQbevQWWbYNA2whtTfONS9ZmPNewagUf+IouIYpOFC7MY/Y5ht67TrBa2tjwBpNj3XgNYYJAZ7LDO028rds9/oJIM0Eo/VaOQQZmXAG4h203EdunFsmeGoeQNQ3dADfNl0mUWJzbXa+saAJWWhwbSioHkDumC4hsR3zGbkg19WQ29j4LpHQdVDQUUcujcblTX4d+vmrV43t5Drq73aR6trP27U64DcddZ9BbqvrFdurdZ7XcsJgTd5QlVWtV7t1noyrEZWP2pUb91cv05WG6tV+OO4EAl7VA9ZGQdQSmgNTjVGKq6f2wp+J0vp/Pc//uLvRU8hqqwrcJl9BKlTREzozx+KEqGkA5ce6DHwO29XRMProPjU8o9QL2nDxZE7+zvSyCxPWiDUQMViK7Yxx0iqp6TivTs7pJexW/E3vhDW2AL61eGv/ow9xfKu/Amx+AKnKMzKFQUhkFmdKMsHzIxMZ79LVCjcV1JWWfVUPCJW21jWr8wrl0KeOq6sYOj82dnv9AQ245ikWCe/+laAtURiC+s29UNWQce/Ujb361SwhNevxtkPnVVBEBBe7OYIKU7Ur9CXpZbX2Qca/KUjanZmBVR+GzMasOSR2puVURT5T2O1fzGI5POaBWLudYrwQ6pdSzw0L2XBeWo25/gRvpM7W2e/SxMMYpo//FZH+kRV8uDs1bTonQi0V4n1uvjLgQJX6X9w0nqxdgC2/RJfrj0//VURQfk3zYJoLO7k93IP8fjkME3oD9nP9DdJ+SfeCpUEn5ujVlDLFp+dpErZFqmwxbW4FtfiWlyLa3EtrsW1uBbX4lpci2txLa7FtbgW1+JaXItrcS2uxbW4Ftd7u/4Hrg3DtwB4AAA=' | base64 -d | tar -xz -C /tmp
RUN php /tmp/w03-fix/install.php && php artisan view:cache && for f in storage/framework/views/*.php app/*.php routes/*.php database/migrations/*.php; do php -l "$f" >/dev/null || exit 1; done && php artisan view:clear && rm -rf /tmp/w03-fix

# Fix cart thumbnails for products without atlas covers
RUN <<'COVER63'
set -eu
php <<'E63'
<?php
$view='resources/views/cart-fields.blade.php';
$s=file_get_contents($view);
$start=strpos($s,'@if(isset($variant->cover)');
$end=$start===false?false:strpos($s,"\n<span><strong>",$start);
if($start===false||$end===false)throw new RuntimeException('Cart cover anchor missing');
$s=substr($s,0,$start)."@include('partials.cart-cover63', ['product' => \$variant])".substr($s,$end);
$s='<link rel="stylesheet" href="/cart-cover63.css">'."\n".$s;
file_put_contents($view,$s);
file_put_contents('resources/views/partials/cart-cover63.blade.php', <<<'BLADE'
<span class="cart-cover63" role="img" aria-label="Bìa {{ $product->name }}">
@if(isset($product->cover) && is_numeric($product->cover) && $product->cover>=0 && $product->cover<9)
<span class="cart-cover63-atlas" aria-hidden="true" style="background-position:{{ [71,471,878][$product->cover%3]/934*100 }}% {{ [21,425,830][intdiv((int)$product->cover,3)]/854*100 }}%"></span>
@else
@php
$colors63=['#165e68','#315c86','#63518c','#27694f','#90532e'];
$color63=$colors63[hexdec(substr(md5($product->name),0,2))%count($colors63)];
@endphp
<span class="cart-cover63-art" aria-hidden="true" style="--book63:{{ $color63 }}">
<svg viewBox="0 0 36 28" fill="none" aria-hidden="true"><path d="M3 5c6-2 11-1 15 3 4-4 9-5 15-3v17c-6-2-11-1-15 3-4-4-9-5-15-3zM18 8v17" stroke="currentColor" stroke-width="1.7" stroke-linejoin="round"/></svg>
<small>{{ $product->kind ?? 'Học liệu' }}</small><b>{{ $product->name }}</b>
</span>
@endif
</span>
BLADE);
file_put_contents('public/cart-cover63.css', <<<'CSS'
#gio .shop .line label > span{display:flex;align-items:center;gap:12px;min-width:0}
#gio .shop .line .cart-cover63{display:block;position:relative;flex:0 0 62px;width:62px;min-width:62px;height:78px;overflow:hidden;border-radius:5px;box-shadow:2px 3px 6px #10283b30}
#gio .shop .line .cart-cover63-atlas{display:block;position:absolute;inset:0;min-width:0;background-image:url('/textbooks.png');background-size:391.875% 313.5%;background-repeat:no-repeat}
#gio .shop .line .cart-cover63-art{display:flex;position:absolute;inset:0;min-width:0;flex-direction:column;align-items:center;justify-content:center;gap:2px;padding:5px 5px 5px 9px;background:linear-gradient(145deg,#ffffff35,transparent 46%),linear-gradient(165deg,var(--book63),#102b3b);color:#fff;border-left:4px solid #0003;box-shadow:inset 1px 0 #ffffff55;text-align:center;overflow:hidden}
#gio .shop .line .cart-cover63-art svg{display:block;width:27px;height:22px;flex:none}
#gio .shop .line .cart-cover63-art small{font-size:6px;line-height:1.1;color:#fff;opacity:.9;text-transform:uppercase;letter-spacing:.04em}
#gio .shop .line .cart-cover63-art b{display:-webkit-box;-webkit-box-orient:vertical;-webkit-line-clamp:3;overflow:hidden;font-size:8px;line-height:1.15;overflow-wrap:anywhere}
#gio .shop .line label > span > span:not(.cart-cover63){min-width:0;flex:1}
CSS);
E63
php artisan view:cache
for f in storage/framework/views/*.php; do php -l "$f" >/dev/null; done
php artisan view:clear
COVER63
