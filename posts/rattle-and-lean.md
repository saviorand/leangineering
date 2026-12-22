---
title: Why did Anthropic make their own Lean?
excerpt: "Lean is the program that mathematicians use to check their proofs, and this year it's been all over the news. Now Anthropic has released Rattle and AnTT, which do something similar for software. What are they, why not just use Lean, and what could it change about how software gets made?"
date: 2026-12-22
draft: false
image: rattle-and-lean-og.png
---

## What is Rattle?

On 17 December Anthropic, the company behind Claude, released a programming language called [Rattle](https://github.com/anthropics/rattle). In five days it collected 30,000 stars on GitHub, the programmers' version of likes. To see what the fuss is about, it helps to go back to 2015.

That year [a few researchers](https://web.archive.org/web/2015/http://envisage-project.eu/proving-android-java-and-python-sorting-algorithm-is-broken-and-how-to-fix-it/) tried to prove that a famous piece of code was correct: the one that Java, Python and Android used to put lists in order. It was running on billions of devices. If any code in the world worked, it was this. They couldn't prove it, and when they looked closer, they saw why. The code was wrong. Give it a very long list in just the wrong order, and the Java version crashed[^timsort].

You could test that code for years and never try that one list. Testing tells you about the cases you tried. A proof tells you about all of them, and if there's a case that doesn't work, you get stuck, like the researchers did.

![Every dot is a case the program could meet, and the cross is the one that breaks it. Black dots have been checked.](static/blog/rattle-and-lean-testing.png)

Rattle is made for writing software with the proof included. You write a program, you write down what it should do, and you or your AI prove that it always does. It has code for putting lists in order too, and that comes with a proof that it always finishes, that the list ends up in order and that nothing gets lost on the way[^sort].

There's a second half to it, called AnTT. An AI can write a proof that looks fine and isn't, so something has to check it, step by step. That's AnTT's job. Rattle is the language for the program, and AnTT is the proof checker.

AnTT is new, but proof checkers aren't. The best-known one is called Lean, and it's had such a year that Nature published [a guide to it](https://www.nature.com/articles/d41586-026-03876-5) this month.

## What is Lean?

Lean does the same job as AnTT, and you can write ordinary programs in it too, so it's both halves in one. Leonardo de Moura started it at Microsoft Research in 2013 to check software, but it was mathematicians who made it famous.

A mathematical proof is a chain of steps, each following from the ones before. When the chain is a hundred pages long, checking it takes experts months, and people get tired and miss things. Andrew Wiles presented his proof of Fermat's Last Theorem in 1993. Two months later a reviewer found a gap in it, and Wiles needed another year to fix it. In Lean you write the steps so that a computer can follow them. It checks every one and never gets tired.

For years this was a niche, because writing proofs that way was painfully slow. Then AI got good at it, and the two turned out to need each other. An AI will write you a convincing proof of almost anything, true or not, and Lean can tell which it is. This autumn it all happened at once.

In September Anthropic announced that Claude had written out a complete proof of Fermat's Last Theorem in Lean. It took 11 days. People had expected it to take years[^fermat].

In November Levent Alpöge, a mathematician at Anthropic, released a proof of the Riemann hypothesis, a question about prime numbers that had been open since 1859. It was worked out together with Claude, and it was 17 million lines long. Nobody could read that overnight, but Lean could check it. A day later the teams behind Lean and its maths library declared "full confidence" that it's correct[^riemann].

That's what the excitement is about. You can now trust a proof before anyone has understood it. Understanding it still takes people, and they're working on it.

## Why did Anthropic make its own?

There are two questions in there: why a new language, and why a new proof checker.

The language is easier to explain, because Lean and Rattle are for different kinds of software. Lean is comfortable to write. It looks after the computer's memory for you, as most modern languages do, and you pay for that with some speed. For most apps that's a good deal. But browsers, operating systems and the other software that apps run on need control over every detail, so they're usually written in languages like C or Rust. Rattle is meant for that kind of work, and it looks a lot like Rust. One of its makers said that you could stretch Lean that far, but it's "not natural"[^natural].

You can also write the program in Rust and do the proofs in Lean. Microsoft does that for its encryption code, with a tool called Aeneas that translates the Rust into Lean[^microsoft]. Rattle is closest to that combination, built as one thing:

| | You write the program in | You prove it in |
|---|---|---|
| Lean | Lean | Lean |
| Rust with Aeneas | Rust | Lean |
| Rattle | Rattle | AnTT |

It also goes a step further. With Aeneas the proof is about a translation of your code. With Rattle it reaches all the way down to the instructions the processor runs.

That still leaves the last column, where Anthropic could have used Lean and made AnTT instead. It says that AnTT is designed for big projects where AI writes most of the code. To show that it can keep up, they translated nearly all of Lean's maths library into it, more than 230,000 theorems.

But new also means untested. Lean has had more than ten years of people trying to break it, and in July somebody still found a way to sneak a false proof past it. It was fixed within hours of being reported[^july]. Rattle is an experiment, and Anthropic itself says not to use it for anything serious yet.

## What's different under the hood?

This part is for the curious. You can skip it and won't miss anything later on.

Every proof checker works from a small set of rules that decide what counts as a proof. Lean's are a version of the calculus of inductive constructions, which sounds worse than it is. "Constructions" means that a proof is something you build, a bit like a program. "Inductive" means that you build things up from simple pieces, the way you get every whole number by starting at zero and adding one.

AnTT's rules are called cubical type theory. You build proofs from simple pieces there too. The big difference is in what "equal" means.

At school you learn that 1/2 and 2/4 are the same number: double the top and the bottom, and you get from one to the other. Lean agrees that they're equal. But it only remembers that they are, and forgets the doubling that got you there[^gavin].

AnTT can remember the way as well. Say one program writes amounts in halves, and another writes the same amounts in quarters. You can go from one to the other by doubling, and back again, without losing anything. For AnTT that's enough to call the two ways of writing equal, and what you've proved about one can be carried over to the other in a single step[^step]. In Lean you'd have to do more of that work yourself.

So where are the cubes? AnTT remembers the way, so it can ask something that never comes up in Lean: are two ways the same? You can also get from halves to quarters through eighths, by multiplying by four and then halving. You end up in the same place as by doubling, but that's one more thing to prove.

The theory draws everything it compares. Compare two points, and you connect them with a line. Compare two lines, like the two ways to get to quarters, and connecting them gives you a square. Compare two squares, and you get a cube. You can keep going like that, and that's how it got its name.

![Black is what you compare, and the dashes are the comparison. Each shape is made of two copies of the one before.](static/blog/rattle-and-lean-cubes.png)

It could be handy for software, where you often want to swap a simple version of something for a faster one that does the same job. But whether most software really needs it is an open question. On [Lean's forum](https://leanprover.zulipchat.com/#narrow/channel/113488-general/topic/Anthropic's.20Rattle) somebody pointed out that almost all proofs about programs are about simple data, where it makes little difference.

## What does this mean for software?

Proving that software works is an old idea that used to cost too much. The best-known example, the core of an operating system called seL4, took twenty person-years. Now that AI can write the proofs, the price is dropping, and big companies have noticed. Amazon uses Lean to check Cedar, its language for rules about who may access what. Microsoft has its encryption code. Google DeepMind has used it on the code inside Signal, the messenger[^industry].

It comes at a good time, because AI also writes more and more of the code itself, faster than people can review it. If a program arrives with a proof, you don't have to take the AI's word for it.

What's left for people is saying what the program should do, and that's harder than it sounds. Say you want your contacts sorted, so you ask for a program whose result is always in alphabetical order, with a proof. Here's one: it deletes all your contacts. An empty list is in perfect order, and Lean accepts the proof. You just never said that you wanted to keep them. Rattle's sorting code promises both: the list is in order, and everything is still in it.

![Both results are in alphabetical order, so both come with a correct proof. Only one is what you wanted.](static/blog/rattle-and-lean-contacts.png)

The same thing happened to Rattle. Within days of the release a developer found [three bugs](https://modulovalue.com/blog/bugs-in-a-verified-parser/) in a part of it that had been proved correct. The proof was fine. The description of what that part should do was slightly off.

So I think programming will become less about typing out how something works, and more about deciding what it should do and writing that down so precisely that a computer can hold the AI to it. I don't know if we'll do that in Lean, in Rattle or in something that doesn't exist yet. The skill is the same in all of them, and you can practise it in the languages people use today.

If you're a developer and want to do that, I'm preparing [a four-week course](/course/?ref=rattle) about it. You bring your own project, in any language, and you don't need any maths. Leave your email there and I'll tell you when it's ready.

---

[^timsort]: Python had the same mistake, but no computer had enough memory for the list that would have set it off. Both were fixed.

[^sort]: It's in [Rattle's core library](https://github.com/anthropics/rattle/blob/main/rattle/library/core/src/slice/sort.rt). The lines that start with `ensures` are the promises.

[^fermat]: Anthropic, ["Formalizing Fermat's Last Theorem"](https://www.anthropic.com/research/formalizing-fermats-last-theorem), which also tells the story of Wiles's gap. The theorem itself was proved in 1995. What's new is that a computer has checked the whole proof.

[^riemann]: [Joint statement](https://leanprover-community.github.io/blog/posts/riemann-hypothesis/) by the Lean FRO and the Mathlib Initiative, 21 November 2026. The Clay Mathematics Institute, which offers a million dollars for a solution, [is taking its time](https://www.claymath.org/news/millennium-prize-problems-update/), because it wants the proof to be understood as well as correct.

[^natural]: [Comment on Hacker News](https://news.ycombinator.com/item?id=50957144) by one of Rattle's three creators, 18 December 2026.

[^microsoft]: [Microsoft's paper](https://arxiv.org/abs/2609.15648) on verifying its cryptographic library, SymCrypt.

[^july]: Leonardo de Moura's [write-up of the bug](https://leodemoura.github.io/blog/2026-8-1-postmortem-for-kernel-soundness-bug-14576/). Lean now comes with [four more checkers](https://leodemoura.github.io/blog/2026-10-15-lean-now-ships-with-verified-kernels/), so that a proof can be checked by several of them.

[^gavin]: The fractions come from ["Why is a Raven like a Writing Desk"](https://scidonia.ai/blog/rational-transport/) by Gavin at Scidonia, which works through them in Lean.

[^step]: AnTT's [library](https://github.com/anthropics/rattle/blob/main/antt/lib/README.md) does this for two ways of writing whole numbers.

[^industry]: See [Cedar](https://lean-lang.org/use-cases/cedar/) and [DeepMind's paper](https://google-deepmind.github.io/code-verification/), which is also where the seL4 figure comes from.
