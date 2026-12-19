# A results page with an ad-redirect link (`uddg=`, percent-encoded, with `+` for a space and an
# `&amp;` that ends it), a plain link whose `&amp;` is one `&`, entities and tags in the title and
# snippet, a result with no snippet, and two blocks that are dropped: an empty title and a link that
# is not http. Every name here is made up.
at = "2026-10-05T10:00:00Z"
origins = ["https://html.duckduckgo.com"]

[lookup]
query = "ada lovelace"
fetches = 1

[[lookup.items]]
title = "Ada Lovelace & the first note"
url = "https://example.test/ada notes?a=1&b=2"
snippet = "A \"first\" program, <not> markup, and it's one line."

[[lookup.items]]
title = "Ada, a plain page"
url = "https://example.test/plain?x=1&y=2"
snippet = ""

[[answers]]
url = "https://html.duckduckgo.com/html/?q=ada%20lovelace"
status = 200
body = '''
<html><body><table>
<div class="result"><h2><a rel="nofollow" class="result__a" href="//duckduckgo.com/l/?uddg=https%3A%2F%2Fexample.test%2Fada+notes%3Fa%3D1%26b%3D2&amp;rut=abc">Ada <b>Lovelace</b> &amp;
   the first   note</a></h2>
<a class="result__snippet" href="//duckduckgo.com/l/?uddg=x">A &quot;first&quot; program, &lt;not&gt; markup,
   and it&#39;s <b>one</b> line.</a></div>
<div class="result"><h2><a rel="nofollow" class="result__a" href="https://example.test/plain?x=1&amp;y=2">Ada, a plain page</a></h2></div>
<div class="result"><h2><a rel="nofollow" class="result__a" href="https://example.test/untitled"> <b></b> </a></h2>
<a class="result__snippet" href="x">Dropped for its empty title.</a></div>
<div class="result"><h2><a rel="nofollow" class="result__a" href="/relative/path">Dropped for its link</a></h2>
<a class="result__snippet" href="x">Not an http link.</a></div>
</table></body></html>
'''
