import Leangineering.Views

/-!
# The course page

A course that doesn't exist yet: the page says what it would be and asks who'd join. The form posts
to the Worker in `worker/`, which stores the answers and sends the reader on to `thanksPage`. It is
a plain HTML form, so it works on the static site and without JavaScript. The names and values of
its fields are the ones `worker/src/index.ts` accepts.
-/

namespace Leangineering.Views

open Html

def signupUrl : String := "https://leangineer-signup.a2svior.workers.dev/"
def contactEmail : String := "hello@leangineer.com"

/-- Copies `?ref=` from the page's address into the form, so a signup says which link it came from.
A constant, so it goes in with `Node.unsafeRaw`. -/
def refScript : String :=
  "<script>document.getElementById('ref').value = " ++
  "new URLSearchParams(location.search).get('ref') || ''</script>"

def week (n : Nat) (name : String) (content : List (Node .phrasing)) : Node .flow :=
  div [
    p ([ span [ (s!"Week {n}" : Node .phrasing) ] { class_ := "thm-label" },
         (s!" ({name}). " : Node .phrasing) ] ++ content)
  ] { class_ := "theorem" }

/-- A question with a list of answers, none of them picked. -/
def choiceField (name question : String) (answers : List (String × String)) : Node .flow :=
  p [
    label [ (question : Node .phrasing) ] { for_ := name },
    select ((option "Choose one" { value := "" } : Node .selectChild) ::
        answers.map fun (value, text) => (option text { value := value } : Node .selectChild))
      { name := name, id := name }
  ] { class_ := "field" }

def signupForm : Node .flow :=
  form [
    p [
      label [ "Your email ", span [ "*" ] {} [("aria-hidden", "true")] ] { for_ := "email" },
      input { type := "email", name := "email", id := "email", required := true }
        [("autocomplete", "email"), ("maxlength", "254")]
    ] { class_ := "field" },
    choiceField "language" "What do you mostly write?"
      [("python", "Python"), ("typescript", "TypeScript or JavaScript"), ("java", "Java or Kotlin"),
       ("csharp", "C#"), ("go", "Go"), ("rust", "Rust"), ("c", "C or C++"), ("ruby", "Ruby"),
       ("other", "Something else")],
    p [
      label [ "What goes wrong with the code your agent writes?" ] { for_ := "problem" },
      textarea "" { name := "problem", id := "problem", rows := "4" } [("maxlength", "2000")]
    ] { class_ := "field" },
    choiceField "payer" "Who would pay for a course like this?"
      [("employer", "My employer, from a learning budget"), ("self", "Me"), ("unsure", "Not sure")],
    choiceField "price" "What would these four weeks be worth to you?"
      [("under-300", "Under €300"), ("300-600", "€300 to €600"), ("600-1000", "€600 to €1,000"),
       ("over-1000", "Over €1,000"), ("unsure", "Not sure")],
    p [
      label [
        input { type := "checkbox", name := "advanced", value := "yes" },
        " I'm also interested in an advanced course on building whole apps in Lean"
      ]
    ] { class_ := "field check" },
    -- Out of sight, so only a bot fills it in. The Worker drops what it sends.
    div [
      label [ "Leave this empty" ] { for_ := "website" },
      input { type := "text", name := "website", id := "website" }
        [("tabindex", "-1"), ("autocomplete", "off")]
    ] { class_ := "trap" } [("aria-hidden", "true")],
    input { type := "hidden", name := "ref", id := "ref", value := "" },
    p [ button [ "Count me in" ] { type := "submit", class_ := "button" } ],
    p [ "By sending this you agree that I can email you about the course. I won't send you anything else." ]
      { class_ := "note consent" }
  ] { action := signupUrl, method := "post", class_ := "signup" }

def privacyNote : Node .flow :=
  details [
    summary [ "What happens to your answers" ],
    p [ "They go to me, Valentin Erokhin, in Vienna, Austria. I use them to plan this course and to email you about it. I don't share them or use them for anything else." ],
    p [ "They're stored in the EU, in a database run by Cloudflare, along with the name of the link that brought you here if it had one. I delete them when you ask me to, and by the end of 2027 at the latest." ],
    p [ "To see, correct or delete them, or to change your mind, write to ",
        a { href := s!"mailto:{contactEmail}" } [ (contactEmail : Node .phrasing) ],
        ". If you think I've mishandled them, you can complain to the ",
        a { href := "https://dsb.gv.at" } [ "Austrian data protection authority" ], "." ]
  ] { class_ := "privacy" }

def coursePage (mode : Mode) : String :=
  let name := "Make Wrong Code Impossible to Write"
  let description :=
    "A four-week course for developers who work with coding agents, planned for 2027. Design the types, the boundaries and the specs, and let your agent fill in the rest."
  layout s!"{name}: Leangineering" description (mode := mode)
    (preview := some { title := name, path := "course/", image := "course-og.png" }) [
    div [
      h1 [ (name : Node .phrasing) ],
      p [ "A four-week course for developers who work with coding agents, planned for 2027" ] { class_ := "venue" }
    ] { class_ := "title-block" },
    div [
      h2 [ "Abstract" ] { class_ := "abstract-title" },
      p [ "A spec in Markdown is a suggestion, and your agent can ignore it. A spec in your types is a rule: code that breaks it doesn't compile." ],
      p [ "Most teams let the agent write first, then try to catch its mistakes with tests and review. In this course you turn that around. You design the types, the boundaries and the specs, and your agent fills in the rest. When it gets something wrong, it finds out before you do." ],
      p [ "You'll still read code, just less of it." ],
      p [ a { href := "course#join", class_ := "button" } [ "Tell me you're interested" ] ] { class_ := "cta" }
    ] { class_ := "abstract" },
    section_ [
      sectionHeading 1 [ "What you'll do" ],
      p [ "You bring a project you already work on, and rebuild the part that matters most." ],
      week 1 "Types first" [
        "Model your domain so that invalid states can't be expressed. If a draft can't be refunded, your code shouldn't be able to say that it was." ],
      week 2 "Specs that run" [
        "Replace prompts and documents with specs your tools enforce. Use types for what your language can express and checks in CI for the rest, so a change that breaks a spec can't be merged." ],
      week 3 "An architecture for agents" [
        "Keep decisions in a small, pure core and push databases and APIs to the edges. The tasks you give your agent get smaller, and the results get easier to check." ],
      week 4 "Proof where it counts" [
        "Prove the part that must never fail, for every input. Depending on your language, the proof is about your code itself or about a port to Lean that's checked against it. Then ship it, and show the group what's proved, what's only tested and what you're still taking on trust." ]
    ],
    section_ [
      sectionHeading 2 [ "A bug nobody can write" ],
      p [ "Here's an order the way an agent might model it." ],
      codeBlock none
        "Order\n  items\n  paid:      yes or no\n  refunded:  yes or no",
      p [ "This allows an order that was refunded but never paid for. Every function that touches an order has to remember that it can't happen, and so does whoever reviews them. Here's the same order with its states spelled out." ],
      codeBlock none
        "Order is one of\n  Draft(items)\n  Paid(items, payment)\n  Refunded(items, payment, refund)",
      p [ "Now a refunded order always has a payment, because there's no other way to make one. Your agent can still write bugs, but not that one. Each thing you put in the types is one less thing to look for in review." ]
    ] { class_ := "post" },
    section_ [
      sectionHeading 3 [ "Who it's for" ],
      p [ "An agent like Claude Code, Codex or Copilot writes a good part of your code. You don't need a maths background, and you don't need to know Lean." ],
      p [ "You can use any language, but the more its types can say, the more they do for you. TypeScript and Rust can say a lot. In Go or untyped Python, more of the work falls to the checks from week 2." ],
      p [ "The plan is a group of six to eight people, with one live session online each week and a few hours of work on your own project in between." ]
    ],
    section_ [
      sectionHeading 4 [ "Going further with Lean" ],
      p [ "Lean takes this idea as far as it goes. Its types can express almost any spec, so the code, the spec and the proof all live in one language, and you can write a whole application that way. ",
          a { href := "blog/realworld-in-lean" } [ "It can be done today" ],
          ", and it would be a separate, advanced course. If that's what you're after, tick the box in the form." ]
    ],
    section_ [
      sectionHeading 5 [ "Who's behind it" ],
      p [ "I'm Valentin, and I run Leangineer, a community for people who build software in Lean. I've built ",
          a { href := "blog/realworld-in-lean" } [ "a web app in Lean" ], ", made ",
          a { href := "blog/lean-anything" } [ "a tool that ports code to it" ], " and written about ",
          a { href := "blog/checking-agent-code" } [ "what a proof about your agent's code does and doesn't tell you" ], "." ]
    ],
    section_ [
      sectionHeading 6 [ "Would you join?" ],
      p [ "The course is a work in progress. Register to get notified when it's ready. Your answers help me shape it." ],
      signupForm,
      Node.unsafeRaw refScript,
      privacyNote
    ] { id := "join" }
  ]

/-- Where the Worker sends a reader who has signed up. -/
def thanksPage (mode : Mode) : String :=
  layout "Thank you: Leangineering" "You're on the list for the course." (mode := mode) [
    div [
      h1 [ "You're on the list" ],
      p [ "Thank you. I'll email you when the course is ready, or if I have a question about what you wrote." ]
    ] { class_ := "title-block" },
    discordInvite
  ]

end Leangineering.Views
