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
