# duckduckgo

A `lookup` component (contract 0.8.1) that answers one web search from DuckDuckGo's HTML results
page. It matches the web reader the core had until now.

## The ask

One GET of `https://html.duckduckgo.com/html/?q=<query>`, the query percent-encoded (every byte
that is not a letter or a digit). A status other than 200 fails the ask with
`the search answered HTTP <status>`.

The page is split on `class="result__a"`, and each block after the first is one result:

| Part | Is |
|---|---|
| url | the first `href` of the block. When it holds `uddg=`, the percent-decoded text after it up to the next `&` (`+` decodes to a space); otherwise the `href` with `&amp;` read as `&` |
| title | the text of the anchor, up to `</a>` |
| snippet | the text after `class="result__snippet"`, up to `</a>` or `</td>`; empty when the block has none |

Text is the HTML with its tags removed, `&amp; &lt; &gt; &quot; &#39;` decoded and each run of
white space made one space. A result is kept when its url starts with `http://` or `https://` and
its title is not empty. The answer holds the first 10 results, which is as many as the host takes.

The core's reader kept any url that began with `http`. This one asks for `http://` or `https://`,
because the host refuses a whole answer that holds any other scheme.

## What a deployment writes

A lookup has no credential and no table, so its manifest has no `[setup]` and names no schema. The
deployment's `[[plugins]]` table (`name`, `from`, `component`, `origins`, and no `schema`) declares
the origin:

```toml
[[plugins]]
name = "duckduckgo"
from = "plugins:<commit>#duckduckgo"
component = "sha256:<hex>"
origins = ["https://html.duckduckgo.com"]
```

A lookup may not set `reaches = "others"`: the host refuses that manifest.

## Tapes

`tapes/*.tape` are core's lookup tapes: the query, the page the host answers, and the hits the
ask must give, or the words of its refusal. A tape holds invented pages and `example.test` urls.

| Tape | Shows |
|---|---|
| `results-page` | a redirect link and a plain link, entities and tags in the text, and two results dropped: an empty title and a link that is not http |
| `twelve-results` | twelve results, of which the first ten are kept |
| `search-down` | a 503 answer, which fails the ask |

## Develop

`cargo clippy -p duckduckgo` lints the parsing. `nix build .#duckduckgo` builds the bundle, and
`nix run .#check -- plugins/duckduckgo` holds it to the host's laws over its tapes.
