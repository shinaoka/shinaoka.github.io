---
layout: single
title: "What I Learned from a Year of Building a Scientific Computing Stack with Agentic AI and Rust"
date: 2026-12-31 12:30:00 +0900
lang: en
excerpt: "Working with AI coding agents in natural language has changed the relationship between researchers and programming languages. This year-end review covers why I unified everything from research prototyping to HPC foundations in Rust, how we designed a composable numerical stack, mechanical verification of AI-written code, operating a 5-layer Agent Swarm across dozens of repositories, and why building an open developer community matters."
permalink: /blog/one-year-of-scientific-computing-with-agentic-ai-and-rust/
toc: true
toc_label: "Contents"
lang_switcher: "**Language:** [日本語](/blog/agentic-ai-to-rust-de-kagakugijutsukeisan-1nen-ja/) / English / [简体中文](/blog/agentic-ai-and-rust-scientific-computing-one-year-zh/)"
---

## Summary

Working with generative AI agents in natural language, where implementation, testing, and optimization run in mechanical loops, has changed the criteria for choosing a programming language in scientific research. Those old criteria assumed that humans typed code by hand and inspected every detail with their own eyes. Once that assumption falls away, there is little reason to split exploratory prototyping and production backends across two languages; using a single compiled language from day-to-day trials all the way down to HPC infrastructure becomes far simpler and more rational. Moreover, if the goal is not a single monolithic application, but a composable ecosystem in which multiple research groups publish, combine, and fork optimized building blocks, Rust stands out today as the strongest foundation capable of pairing an industrial-strength package manager (Cargo) with uncompromising, GC-free multi-threaded CPU control.

Even in an era when AI writes code rapidly, having AI emit raw machine code for an entire large-scale codebase does not make sense. Generating code is easy, whereas verifying its correctness is hard. Strong type systems, systematic mechanical testing and numerical oracles, and eventually formal verification only grow more valuable. The human researcher's role is shifting away from reading every line of implementation and toward choosing the shared abstractions on which an entire ecosystem can stand (such as the thread-team substrate [`threadteam`](https://github.com/tensor4all/threadteam-rs) and a loosely coupled numerical stack), formulating the scientific problems, and defining the verification criteria.

To sustain development across dozens of interdependent repositories, we now run a 5-layer [`agent-swarm`](https://github.com/shinaoka/agent-swarm) over a self-hosted Matrix server, splitting context and responsibility across layers and enforcing cross-provider model reviews alongside automated gates. Now that software development velocity has scaled, the next bottlenecks are diverse physical hardware for reproducible benchmarking and, above all, cultivating an open human developer community that grows the stack and real-world applications such as first-principles codes together. Rust itself is not the final endpoint; by accumulating algorithms, clear specifications, thorough test suites, and partial formal proofs as portable assets, we aim to stay ready to migrate alongside AI when the next generation of languages matures five or ten years down the road.

---

## Foreword: Where We Stood a Year Ago and Where We Are Today

Roughly a year ago, between December 2025 and January 2026, I published the following articles and notes on language choices for scientific computing in the generative AI era:

- [Why I Migrated from C++ to Rust (Development Experience in the Age of Generative AI)](https://shinaoka.github.io/blog/why-i-migrated-from-cpp-to-rust-development-experience-in-the-age-of-generative-ai/) (December 2025; [Japanese original](https://shinaoka.github.io/blog/naze-cpp-kara-rust-he-ikoushitaka/))
- [On Julia's future (Developer Experience in the Era of Generative AI)](https://shinaoka.github.io/blog/on-julias-future-developer-experience-in-the-era-of-generative-ai/) (January 2026, co-authored with Satoshi Terasaki; [Japanese original](https://shinaoka.github.io/blog/julia-no-ikirumichi/))
- [Agentic AI Coding × Rust](https://shinaoka.github.io/docs/agentic-ai-coding-rust)

Over my career in computational physics, I have used Fortran, C++, Python, Julia, and Rust extensively in real research projects. A year ago, my working assumption was a two-tier division of labor: write solid backend libraries in Rust, and carry out day-to-day research exploration in Julia. At the very end of *On Julia's future*, however, we made the following prediction:

> Once an era arrives where natural language can handle everything end-to-end, from data analysis to visualization (it is near), humans do not care what tools the AI uses behind the scenes. At that point, the role of dynamic programming languages as a bridge between humans and machines will be replaced by natural language.

After spending all of 2026 building and operating a scientific computing stack at full speed with autonomous coding agents (Agentic AI) and Rust, that prediction has become my daily reality. The main point of this post is not "I like Rust, therefore I use Rust." Rather, it is a one-year record of **how generative AI has changed the relationship between researchers and programming languages, and how our numerical infrastructure design and development organization evolved in response**.

---

## 1. Why I Unified Even Day-to-Day Research Prototyping into Rust

### What Changes When Humans Stop Reading Code Line by Line

Looking back, I have not opened a Jupyter Notebook once in over a year.

My standard research workflow today is to discuss physics and algorithms in chat with models such as ChatGPT or Claude, have AI agents write both the implementation and the tests, and review the execution and verification reports they bring back. Writing implementation code by hand or reading every low-level detail of generated source code with my own eyes has largely disappeared from my routine. That single shift decisively changed my language choice.

When humans wrote and read every line themselves, the conciseness of dynamic languages like Python or Julia and the immediacy of REPLs and Notebooks carried tremendous value. Once a researcher gives instructions in natural language and no longer inspects low-level implementation lines directly, whether the source code is terse ceases to be essential. Modern AI models generate tokens fast as well. What a researcher actually needs is **for AI to produce robust code and for the results to be mechanically verifiable**.

Under those conditions, even exploratory research trials might as well be done in Rust from the start. Historically, Julia tried to solve scientific computing's "two-language problem" (prototyping in a dynamic language, then rewriting in a fast static language for production) by making a dynamic language fast. In an era of AI-assisted research, a much simpler solution has opened up: **use a low-level compiled language, Rust, consistently across every layer from HPC foundations to everyday research prototyping**.

### My Current View on Julia, After Years of Advocating It

Because I spent several years actively advocating Julia and appreciating its strengths, I want to put on record why I changed course. To be clear, what follows is a conclusion drawn from my own research style and experience in large-scale numerical computing; it is not meant as an exhaustive judgment for every Julia user or every subfield of computational science.

Within the circles I observe, I see multiple ongoing efforts to rewrite major numerical codes in Rust, whereas I no longer sense comparable momentum behind starting new large-scale HPC codes in Julia. Julia retains real value in education, for instance when high-school or undergraduate students experience numerical concepts for the first time and learn what scientific computing is about. Even in education, though, it is one option among Python, C, Rust, and others rather than the sole choice. For students entering practical research stages such as a bachelor's, master's, or doctoral thesis who want to acquire modern computational engineering skills, I would start directly with Rust today.

My personal impression is that Julia may find a clearer path by focusing on areas like education rather than chasing ever higher peak performance. At the very least, I am no longer someone who promotes Julia for HPC.

---

## 2. Why a Package System Still Matters in the AI Era: Monolithic App vs. Ecosystem

### Language Requirements Depend on What You Are Building

One might ask: if AI can generate code quickly, do we still need package managers or external libraries at all? In practice, the answer depends on your stance: **are you building a single self-contained monolithic application, or are you building an ecosystem of composable libraries shared across a research community?**

If your goal is a single monolithic application, having AI write custom routines from scratch or vendor code directly into one big repository can work to some degree. That is not what I am trying to build. My goal is a **composable ecosystem** in which small research groups can easily publish libraries reflecting their own expertise, other groups can pull in and combine those components, fork and adapt them whenever specifications do not quite match, and publish new libraries on top.

Why is that still essential in the AI era? Take dense linear algebra as one example. Hardware-aware low-level optimization remains genuinely hard. Even with AI assistance, an ordinary physicist starting a physics project does not want to re-optimize every kernel from scratch for a specific CPU microarchitecture and cache hierarchy each time. Sharing well-tested, heavily tuned components as packages that anyone can depend on, or fork and modify when needed, remains indispensable.

### Putting Automatic Differentiation in Perspective and Keeping `tenferro` Non-Monolithic

Viewed from the same angle, the role of **automatic differentiation (AD)**, which frameworks like PyTorch and JAX brought to the center of scientific computing, is also going to shift somewhat in the AI era.

When you are composing complex models out of many operations and experimenting rapidly with gradients, general-purpose AD is undeniably convenient. If all you need is fast evaluation of derivatives for a specific physical quantity or function, however, it is now much easier to have AI derive the analytic derivatives symbolically (the equivalent of manual differentiation) and implement them as specialized, optimized kernels. In both runtime speed and memory footprint, specialized derivative code often beats a general AD tape. For example, [`llmlip.rs`](https://github.com/mizukami-group/llmlip.rs), a fast inference engine for machine-learning interatomic potentials (MLIPs) developed by Wataru Mizukami's group at Osaka University, achieves lightweight high-speed inference without PyTorch's general autograd by using hand-crafted VJP/JVP kernels.

For that reason, in our tensor runtime **[`tenferro`](https://github.com/tensor4all/tenferro-rs)**, we provide both eager-mode and JAX-style traced AD (including VJP, JVP, HVP, and complex SVD/QR rules), yet treat **AD strictly as opt-in**. This serves researchers migrating from Python (JAX or PyTorch) while letting users who prefer analytic derivatives or direct kernel calls avoid unnecessary framework overhead.

Equally important, `tenferro` is deliberately not designed as a monolithic mega-framework. Underneath `tenferro` sit small, standalone optimized crates that have zero dependency on `tenferro` itself:

- **[`colmat-rs`](https://github.com/tensor4all/colmat-rs)**: pure-Rust dense and sparse linear algebra (derived from [`faer`](https://codeberg.org/sarah-quinones/faer))
- **[`strided-rs`](https://github.com/tensor4all/strided-rs)**: shared strided multidimensional array views and permutations
- **[`tcontract-rs`](https://github.com/tensor4all/tcontract-rs) / [`cpueinsum-rs`](https://github.com/tensor4all/cpueinsum-rs)**: transpose-free tensor contraction and N-ary einsum kernels
- **[`tlinalg-rs`](https://github.com/tensor4all/tlinalg-rs)**: batched SVD, QR, and Hermitian eigendecomposition

Whenever users want, they can skip `tenferro` entirely and combine or fork these lower-level crates directly. A loosely coupled, composable stack of small pieces fits AI-era scientific computing far better than an all-or-nothing framework.

### Three Requirements for a Scientific Computing Foundation

All of this boils down to three requirements for a foundational language in AI-era scientific computing:

1. **A package system capable of sustaining a composable ecosystem.**
   Small research groups must be able to publish independent building blocks that others can recombine. Pioneering this development style in scientific computing was one of Julia's genuinely revolutionary contributions. Rust inherits that strength through Cargo and [crates.io](https://crates.io/), while adding multi-crate workspace management and instant terminal publishing via `cargo publish` that scale smoothly to large multi-repository projects.
2. **Large-scale development scalability through a strong type system and ownership.**
   When multiple AI agents concurrently modify code spanning dozens of crates, trait bounds, algebraic data types, ownership and borrowing checks, and static thread-safety guarantees via `Send` and `Sync` act as machine-enforced contracts across component boundaries. Catching interface mismatches and data races immediately at compile time, rather than waiting until a specific runtime path happens to execute as in dynamic languages, is a crucial prerequisite for scaling AI-driven development.
3. **The ability to push multi-threaded CPU performance to its limit.**
   GPUs are vital, of course, yet CPU performance remains critical across scientific computing. Moreover, GPU execution mostly calls underlying vendor runtimes such as CUDA or ROCm, making it relatively independent of the host language. Multi-threaded CPU execution, by contrast, requires zero garbage-collection (GC) pauses and fine-grained control over thread placement and scheduling.

Right now, Rust is the only language I see that can credibly satisfy all three requirements at once: a strong package ecosystem, scalability through types and ownership, and uncompromising multi-threaded CPU control.

### Addressing the Question: "Isn't C++ the Standard for HPC?"

At this point, many HPC practitioners will naturally ask: "In HPC, isn't C++ the obvious choice, especially given how deeply low-level ecosystems like CUDA are tied to C++?"

I am well aware that C++ currently dominates HPC, and I have no intention whatsoever of rejecting C++ interoperability or low-level GPU ecosystems like CUDA. In fact, our stack dynamically loads runtimes such as CUDA and MPI at execution time and exposes C ABIs so our libraries can be called cleanly from C, C++, and Fortran.

The main reason I still do not choose C++ as our foundational language is the absence of a single unified package manager and build system. C++ has multiple competing build and packaging tools, and whenever a research group tries to publish a library for other groups to consume with transitive dependencies, it becomes exceedingly difficult to provide a build setup that works robustly across diverse environments without friction for downstream users. I felt that friction firsthand for years while maintaining C++ numerical libraries.

Some also argue that because modern AI agents can resolve dependencies and compile repositories pulled straight from GitHub on your behalf, lacking a unified package manager is no longer a real problem. If all you want is to build an existing standalone application once on your own machine and run it, that is indeed true much more often today. In a living ecosystem, however, where multiple research groups continuously update and recombine dozens of interdependent libraries and AI agents themselves run hundreds of cross-repository builds and verification checks every day, having AI improvise ad-hoc build fixes per environment does not scale in either reproducibility or cost. Deterministic dependency resolution through a proper package manager is what frees AI capacity from babysitting build scripts so it can focus on algorithms, optimization, and verification.

Knowing full well that C++ is today's mainstream in HPC, if we are going to build a new composable ecosystem together with AI agents, I want to help pioneer the adoption of Rust in HPC.

---

## 3. The Most Important Design Decision in `tensor4all`: `threadteam`

Choosing Rust does not automatically make numerical code fast. Rust itself lacked an HPC-grade parallel execution substrate, and we had to build one.

Parallelism in Rust is not baked into the language specification. [Rayon](https://github.com/rayon-rs/rayon), the de facto standard crate, works well for general work-stealing tasks, but it does not give HPC code fine control over which thread is pinned to which physical core, how threads are partitioned into sub-teams and held across calls, or how idle threads wait on shared compute nodes.

In **[`tensor4all`](https://tensor4all.org/)** (which began full-scale Rust development in January 2026 and has grown into a [pure-Rust numerical stack](https://tensor4all.org/tensor4all-meta/stack/) spanning 56 repositories and over 150 crates), our single most important architectural decision was extracting thread management into a standalone shared crate called **[`threadteam`](https://github.com/tensor4all/threadteam-rs)**. Our long-term goal is for `threadteam` to play a role in Rust analogous in spirit to OpenMP, usable not just inside our own stack but by any external numerical library. Because it owns no process-wide global thread pool, it coexists safely inside MPI jobs or foreign language runtimes.

### Why Existing Vendor Libraries Such as MKL Are Not Enough

On top of `threadteam`, we built **[`colmat`](https://github.com/tensor4all/colmat-rs)**, a dense and sparse pure-Rust linear algebra library forked and heavily reworked from `faer`. A natural question is why we did not simply bind to established BLAS and LAPACK implementations such as Intel MKL, AMD AOCL, or OpenBLAS.

First, on raw single-library speed: in our [public `colmat` benchmarks](https://tensor4all.org/colmat-benchmark/) (`colmat` 0.34.0, `f64` and `c64`, matrix sizes `n = 32` to `768`, 1 to 8 threads, 720 cells per vendor), provisional measurements on an AMD Zen 5 host (Ryzen AI 9 HX 470) show `colmat` outperforming Intel MKL 2026.2 in 615 of 720 cells (85%, median speedup 1.32x), OpenBLAS 0.3.32 in 620 cells (86%, median 1.23x), and AMD AOCL 6.0.0 in 392 cells (54%, median 1.01x). On a 64-core AMD EPYC 7702P (Zen 2, 16 to 60 threads against MKL), it wins 141 of 180 cells. At the same time, we openly publish every regime where vendor libraries still win, including small `eigh` and `qr` problems, certain GEMM shapes, and comparisons against MKL on Intel Xeon (Cascade Lake). Beating vendor libraries in every single cell is not the goal; what matters is demonstrating that pure Rust can achieve competitive, production-grade dense linear algebra performance.

The **deeper reason for owning linear algebra in pure Rust, however, is the programming model**.

Suppose you have a 128-thread CPU node and want to split it into 8 teams of 16 threads each, running medium- or small-scale matrix multiplications and factorizations concurrently inside each team. Tensor network algorithms and multi-level numerical solvers need this kind of flexible nested parallelism all the time.

While vendor-specific thread-count controls and OpenMP nested regions exist, the standard BLAS and LAPACK interfaces inherited from the Fortran era **have no abstraction for a caller to pass an explicit thread team (specifying which pinned threads on which cores to execute on) into a routine**. As a result, crossing library boundaries inside an outer parallel loop routinely triggers competing spin loops, quadratic oversubscription, or silent fallback to single-threaded execution.

Our measurements while tuning `colmat` and `threadteam` showed that at higher thread counts, thread ownership and placement affect wall time just as much as arithmetic count. On a 64-core EPYC running 16-thread QR factorization (`n = 512`), unpinned execution suffered severe slow outliers in 11 out of 20 runs, whereas CPU pinning reduced slow outliers to 0 out of 20. On a Ryzen host running LU factorization (`n = 512`), placing the leader thread alongside the worker threads cut runtime from 231 ms down to 0.9 ms. Holding a team across calls rather than rebuilding pools cut `n = 128` GEMM dispatch on a 64-core host from 16 ms to 0.02 ms. None of this can be controlled from outside a library that hides its own internal thread pool.

It is true that if you hand-tune bottleneck kernels with SIMD intrinsics or inline assembly, C, C++, and Fortran can reach the exact same single-kernel speed. That equivalence does not extend to languages constrained by a garbage collector or lacking fine-grained thread placement and team management, because code-level tuning alone cannot remove runtime constraints in multi-threaded execution. And once we compare Rust against GC-free low-level languages like C, C++, and Fortran, Cargo's package system gives Rust a decisive advantage whenever we combine a thread substrate like `threadteam` with independent kernel crates like `colmat`, `tcontract`, and `tlinalg` across diverse machines. Even more than optimizing any single library, **choosing the shared abstractions and substrate on which a whole ecosystem can stand** is one of the central jobs left to human researchers.

---

## 4. Optimization, Trust, and Formal Verification When AI Writes Numerical Code

### From Visual Inspection to Benchmark-Driven Mechanical Optimization

Some collaborators still emphasize that humans should inspect source code with their own eyes, arguing that reading code reveals optimization opportunities. In my current experience, AI agents already carry out the actual optimization work in `tensor4all`. Once we set up comprehensive benchmark suites and profiling harnesses, agents run them mechanically, identify bottlenecks, and iterate on fixes.

Having a human read every inner loop to spot micro-optimizations matters far less than it used to. Even if heavily optimized code becomes somewhat harder for a human to scan casually, that is far less painful when humans no longer hand-edit those inner lines every day. Needless to say, this does not mean neglecting architecture or maintainability. Humans remain firmly responsible for layering, crate boundaries, abstractions, public APIs, and numerical algorithm design, while delegating low-level implementation and iterative tuning to AI backed by mechanical checks.

### Why I Disagree with "Human Code Is Trustworthy, AI Code Is Not"

In scientific computing communities, one often hears that human-written code can be trusted whereas AI-written code is too risky to trust. That dichotomy feels misplaced to me. No human can visually trace every execution path and edge case of a nontrivial numerical codebase either, and plenty of human-written research codes run in production with sparse test coverage. The fact that a human typed the characters is not a certificate of correctness.

A concrete example comes from [`tenferro-sci-rs`](https://github.com/tensor4all/tenferro-sci-rs), our ongoing pure-Rust effort covering SciPy-equivalent scientific routines. We validate ports mechanically against broad numerical reference data drawn from SciPy ([`xsf`](https://github.com/scipy/xsf) special functions and `scipy.optimize`), arbitrary-precision [`mpmath`](https://github.com/mpmath/mpmath), and SciPy's official reference tables [`scipy/xsref`](https://github.com/scipy/xsref). Doing so catches bugs in our own Rust code, of course, **and it also uncovers real defects in the established upstream libraries and reference tables themselves** (documented publicly in [`docs/upstream-issues.md`](https://github.com/tensor4all/tenferro-sci-rs/blob/main/docs/upstream-issues.md)):

- **Precision loss in high-precision reference tools and tables**: `mpmath`'s Hurwitz zeta function `mp.zeta(s, a)` lost relative accuracy for tiny values; we reported this upstream and it was fixed ([mpmath/mpmath#1198](https://github.com/mpmath/mpmath/issues/1198), [PR #1199](https://github.com/mpmath/mpmath/pull/1199)). In `scipy/xsref`, 54 rows of the `beta` and `betaln` reference tables were generated at fixed working precision (`dps=100`), producing wrong reference values whenever the two arguments had a wide exponent gap and leaving error tolerances set to `1.0` or `inf` where regressions could go unnoticed.
- **Edge-case cancellation and overflow in SciPy**: In complex hypergeometric `2F1` and Kummer confluent hypergeometric `1F1` evaluations, mechanical testing flagged severe transformation cancellation (for instance, an input whose true value is `-5.698 + 5.244i` where SciPy 1.16.3 returns `1.23e26 + 2.03e26i`; see [scipy/xsf#463](https://github.com/scipy/xsf/issues/463) and [tenferro-sci-rs#353](https://github.com/tensor4all/tenferro-sci-rs/issues/353)), `NaN` (`inf * 0`) outputs for finite values at `|Re z| >= 710` due to multiplying `exp(z)` and `exp(-z)` separately ([tenferro-sci-rs#175](https://github.com/tensor4all/tenferro-sci-rs/issues/175)), as well as overflow and sign-inversion edge cases near floating-point limits in `scipy.optimize` numerical differentiation and scalar minimization.

Matching an existing implementation alone does not guarantee perfection. And while applying code to frontier physics problems where nobody yet knows the exact answer (such as a new perturbation theory) is understandably intimidating, visual reading by a human never guaranteed the absence of subtle bugs in complex formulas either. What actually matters is not who typed the code, but how systematically and continuously we test boundary cases, precision, overflow, zero steady-state heap allocations, and nightly oracles such as `colmat`'s adaptation of [16 official LAPACK 3.12 test suites](https://github.com/tensor4all/colmat-rs/blob/main/docs/lapack-validation.md).

Encountering upstream bugs during these checks has highlighted another practical shift. When an upstream project prohibits or restricts AI-assisted issue reports and contributions, giving findings back becomes genuinely difficult. In our workflow today, GitHub Issues and Pull Requests are no longer prose essays written by hand solely for human eyes; they serve primarily as structured interfaces for AI agents, carrying exact reproducers and verification data. Every maintainer and project has their own philosophy and constraints, so no single workflow can be forced on everyone. Speaking candidly from my own experience, however, I increasingly feel greater trust in software that is actively maintained and continuously stress-tested with AI-driven verification, and I find collaboration far more efficient with developers who share that mode of communication through AI.

### "Why Not Have AI Emit Raw Machine Code?" Generation Is Easy, Verification Is Hard

When I present this workflow at workshops, someone occasionally asks: "If humans no longer read source code, why bother with a language like Rust at all? Why won't AI just emit raw machine code or assembly directly?" I think that goes a step too far.

For sharply isolated hotspot kernels, such as matrix-multiplication microkernels or high-speed inference primitives like Osaka University's [`llmlip.rs`](https://github.com/mizukami-group/llmlip.rs) mentioned earlier, having AI aggressively optimize down to low-level intrinsics or assembly is indeed effective and will become even more common.

Generating an entire library or application of several hundred thousand to a million lines directly in machine code, on the other hand, makes no sense. The reason is simple: **for AI, generating code is easy, but verifying code is hard**. The only reason we can currently run many AI agents concurrently across dozens of repositories is that Rust's type system and ownership model mechanically enforce contracts across component boundaries at compile time, providing the scalability that large codebases require (even though in numerical computing, passing type checks is still only a necessary condition alongside the numerical accuracy checks described above). Stripping away structure and type safety at large scale causes errors to multiply uncontrollably and destroys verifiability.

Look at **[Rattle](https://github.com/anthropics/rattle)**, an experimental systems language recently released as a research preview by Anthropic, one of the frontier AI labs. Rather than retreating toward raw machine code, Rattle moves in the exact opposite direction: **Rust-like syntax and types combined with dependent types and mechanized precondition/postcondition proofs**. Precisely because AI generates massive volumes of code and human line-by-line review becomes the bottleneck, languages equipped with strong type systems and machine-checkable specifications become more valuable, not less.

### Moving Toward Formal Verification

No matter how thorough a test suite is, testing alone cannot prove correctness over all possible inputs. Ultimately, bringing **formal verification** into scientific computing libraries is the right long-term direction.

As AI becomes better at writing formal proofs with lower overhead, specifying required mathematical and structural invariants formally and checking mechanically that the implementation satisfies them will become practical. Of course, the question of whether the formalized specification itself matches the intended physics still remains, and humans must examine that carefully. Together, those two layers form a double check between human intent and machine-verified execution. Within `tensor4all`, we have already begun small-scale trials, such as model checking with [Kani](https://github.com/model-checking/kani) in [`colmat-next`](https://github.com/tensor4all/colmat-next-rs) and formal verification of contiguous mutable buffer splits using [Creusot](https://github.com/creusot-rs/creusot) in `tenferro`.

---

## 5. Agent Swarm: Operating Dozens of Repositories and 10 to 20 Concurrent Workers

### Why Hierarchical Multi-Agent Management Became Necessary

Once `tensor4all` grew to 56 repositories and more than 150 crates, isolated single-repository development ceased to be enough. Delivering ecosystem-wide features routinely requires multi-repository dependency chains: updating a foundational crate upstream, propagating the change into mid-level libraries, and updating downstream applications.

Tracking those chains manually one by one is unsustainable, and a single human directly supervising 10 to 20 concurrent AI workers quickly hits cognitive limits. Rather than merely spinning up more parallel models, we needed a management system that **splits context windows, scopes responsibilities, and coordinates cross-repository dependencies**. That led us to build and operate **[`agent-swarm`](https://github.com/shinaoka/agent-swarm)** (after introducing it in October 2026, monthly merged PRs across the organization scaled from roughly 200 to 300 per month to over 1,200 to 1,400 per month).

### A 5-Layer Architecture on a Self-Hosted Matrix Server

![5-layer Agent Swarm architecture over a self-hosted Matrix server](/assets/images/agent-swarm/agent-swarm-hierarchy-en.svg)

Our current operational setup consists of five layers communicating over a self-hosted server running **[Matrix](https://matrix.org/)**, the open decentralized chat protocol:

1. **Human Researcher (Shinaoka)**: sets research problems and makes final architectural decisions.
2. **Human-Facing Session (high-capability models such as ChatGPT/GPT or Claude)**: sits between the human and the Superagent, retaining conversational history and big-picture intent to catch mismatches or oversights between instructions and incoming reports.
3. **Superagent**: oversees the entire ecosystem, manages multiple Lead agents, and coordinates cross-repository work.
4. **Lead Agents**: own specific projects or repository groups, coordinate upstream and downstream updates, and dispatch design, implementation, and review tasks to workers.
5. **Workers (10 to 20 running concurrently)**: execute focused tasks such as drafting designs, writing code and tests, investigating bugs, and reviewing PRs. Leads and the Superagent stick mainly to lightweight judgment and coordination, spawning dedicated workers whenever deep design analysis or heavy PR review is required.

This hierarchy reflects **a division of context windows and responsibilities** rather than a simple ranking of model intelligence.

Our initial October 2026 setup actually had no Lead layer; the Superagent managed every worker directly in a nearly flat structure. As workers and projects multiplied, the Superagent's context quickly overflowed and mistakes rose. Introducing multiple Leads and adding a high-level human-facing session above the Superagent yielded concrete improvements:

- Multi-step dependency chains across repositories A → B → C rarely stall or get forgotten mid-flight.
- Simple state errors, such as assuming a crate still needs a version bump when it was already published, are caught and corrected by the upper session.
- Upper layers maintain an accurate view of global progress without loading every repository's low-level details into a single context.

### Shared Decision Criteria and Cross-Provider Mutual Review

To keep agents aligned, alongside per-repository READMEs we maintain a shared, independently versioned rule set ([`tensor4all-agent-rules`](https://github.com/tensor4all/tensor4all-agent-rules)) referenced by every repository, and both the Superagent and Leads have access to documents recording past architectural decisions. For particularly subtle new designs, I open an independent Claude or GPT session outside normal Swarm traffic to debate the design thoroughly first; once settled, we file a GitHub Issue and hand it over to Agent Swarm for task breakdown, implementation, review, and verification.

On model selection and cost, we combine several subscriptions and APIs while relying heavily on **DeepSeek V4.1 Flash** as one of our main worker workhorses. Its very low cost and solid capability make it well suited to running 10 to 20 agents continuously. Individual workers do make mistakes, so we compensate through the upper human-facing session, automated verification gates, and **mandatory cross-provider mutual review**.

Specifically, our worker pool deliberately mixes DeepSeek, Gemini, Claude, and GPT, and **every PR must receive a whole-diff review from a model belonging to a different provider family before merge**. A PR implemented by DeepSeek is reviewed by GPT, Gemini, or Claude; a PR implemented by GPT is reviewed by Claude or Gemini. Having distinct model families implement and review reduces correlated blind spots compared with single-model loops. Naturally, cross-provider review is never treated as proof of correctness on its own; it always operates together with automated tests, benchmarks, and repository rules.

### Rust's Main Pain Point at Multi-Agent Scale: Build Times and Intermediate Artifacts

Running this setup has also spotlighted my main practical frustration with Rust: build heaviness and, above all, **the sheer disk footprint of intermediate build directories (`target/`)**.

On compile time alone, while Rust is certainly slower than languages like Go, compared against C++ or Julia (including JIT warm-up and precompilation) as actually used in scientific computing, single-tree compile times do not bother me much. Lowering optimization levels during development and splitting code into well-factored crates for parallel compilation handle routine work well enough.

The pain surfaces when, say, eight agents work concurrently in separate Git worktrees on a single mini-PC. Because Cargo duplicates compiled dependency artifacts inside each worktree's `target/` directory, redundant builds pile up and a 1 TB SSD fills up surprisingly fast (DWARF debug symbols are the biggest culprit, so our rules enforce `debug = 0` across all default profiles).

Unlike runtime GC pauses or missing thread primitives, build times and disk usage **can ultimately be brute-forced with hardware** by throwing more CPU cores and larger SSDs at the machine. So the issue is not fatal, yet because AI-driven development spins through `implement → compile → test → fix` loops thousands of times, making this loop leaner directly accelerates research.

Encouragingly, tools targeting this exact bottleneck are emerging fast:

- **[Kache](https://github.com/kunobi-ninja/kache)**: a compiler cache that shares Rust build artifacts across separate worktrees and repositories, which we already run in production.
- **[Forge](https://forge.prismsdk.dev/languages)**: a new drop-in replacement effort for the Rust compiler whose development is advancing rapidly with AI assistance. In tests on my local development setup, Forge already compiles and passes tests across most of `tensor4all`, which feels very promising (though full compatibility across all features and hosts or LLVM-level runtime optimization is not yet guaranteed, and runtime code generation still has room to mature). Looking ahead, cross-worktree artifact sharing, function-granular incremental reuse, and smoother dynamic-linking options during development are improvements I eagerly anticipate.

Seeing compiler and tooling solutions appear at this pace highlights **the advantage of Rust's massive developer community spanning industry as well as academia**. Because build times and disk footprints under parallel agent workloads hurt companies and systems engineers worldwide just as much as they hurt us, the broader ecosystem pours engineering effort into solving them, and our scientific research reaps the benefit directly.

---

## 6. What Comes Next: Benchmark Hardware, Developer Community, and Mainstream HPC Applications

### Hardware, Not Coding Speed, Is Becoming the Bottleneck

Now that Agent Swarm has scaled software development throughput, the limiting factor is shifting toward **physical hardware for benchmarking**.

Optimizing numerical software requires reproducible, low-noise measurements to compare candidate implementations fairly. Investigating multi-threaded CPU scaling and NUMA placement in particular calls for dedicated access to diverse machines, including dual-socket and multi-socket servers that we do not currently have in-house. Today we piece measurements together using temporary cloud instances on AWS and supercomputers at ISSP (the Institute for Solid State Physics). Including high-end GPUs, no single university group can realistically buy and maintain every relevant hardware architecture on its own.

Growing the ecosystem to a point where hardware vendors such as AMD or Intel provide test-hardware access and support would change the picture substantially, which is one reason we intend to engage proactively with the HPC industry. At the same time, the most important key to overcoming hardware limits and expanding the science itself is **the human developer community**.

### Building an Open Developer Community, Not Just Publishing Code

When Agent Swarm enables a single lab to produce vast amounts of code and tests, it might be tempting to imagine that one group could build everything alone. Simply uploading crates to crates.io, however, does not create an ecosystem. **A real ecosystem is the community of researchers and developers who use, debate, and grow those tools together in complementary ways.**

No matter how fast AI writes code, formulating diverse physical and computational problems, inventing new algorithms, and validating behavior across varied supercomputers cannot be done by one PI or one research group. Participation does not need a single rigid template either: some collaborators co-maintain core crates, others run the stack in domain applications and report bottlenecks, others build new domain libraries on top, and still others fork components to test new ideas.

For that reason, `tensor4all` invests actively in cultivating an [open international developer community](https://tensor4all.org/community.html), not merely pushing code to GitHub. Five research groups across Europe and Asia currently participate as long-term core groups, with repository maintainership distributed across institutions. Through daily discussions in our [open Matrix space](https://tensor4all.org/matrix.html), monthly online developer meetings, and in-person workshops and meetups, we also share governance practices for human-and-AI collaboration, provenance tracking, and scientific credit. Beyond `tensor4all` itself, I hope to help nurture the broader, still-forming **developer community for scientific computing and HPC in Rust** both in Japan and internationally.

Precisely because AI can now generate individual pieces of implementation code, I hope and expect that forming shared foundations and open developer communities on which many researchers can build will increasingly be recognized and valued as a core scholarly contribution in its own right.

### Beyond Generic Backends: Moving into First-Principles Codes and Mainstream HPC

In my view, the fact that Julia adoption remained concentrated in parts of academia such as physics and mathematics without penetrating mainstream operational HPC more broadly offers an important lesson. Preventing scientific Rust from staying confined to a narrow niche requires more than generic numerical backend libraries.

It is essential to **migrate and build full-scale computational science applications that run heavily on production supercomputers, such as first-principles electronic-structure codes, in Rust** (I have started developing an experimental plane-wave first-principles code in Rust called **[`tenro`](https://github.com/shinaoka/tenro-rs)**). Rather than keeping such efforts inside a single group, growing them as a complementary multi-group ecosystem used in real HPC workloads can create a virtuous cycle engaging hardware vendors, supercomputing centers, and computational science communities together.

### Closing Thoughts: Rust Itself Is Not the Final Destination

After explaining why I moved all-in on Rust, I want to close by emphasizing that **I am not attached to the Rust language for its own sake**.

Rust was designed for human programmers before generative AI became ubiquitous. It is an outstanding language, yet there is no guarantee that it represents the ultimate optimum for the AI era. Experimental efforts such as Anthropic's [Rattle](https://github.com/anthropics/rattle) (currently an unmaintained research preview rather than a production-ready migration target) already hint at new designs where formal verification sits at the core of the language and toolchain.

Ecosystem transitions take years, so new experimental languages will not take over overnight, and switching foundational languages every year would be irrational. Over a five- to ten-year horizon, however, a next-generation language combining a great package ecosystem, uncompromising multi-threaded CPU performance, and native machine-checkable verification may very well mature. When that happens, we should be ready to move again.

That is why, even as we invest fully in Rust today, we consciously avoid tying our designs too tightly to Rust-specific quirks. As long as well-structured codebases, explicit specifications, comprehensive test suites, and partial formal proofs remain as accumulated assets, we should be able to translate and carry the entire ecosystem forward into the next generation of languages together with AI.

<div class="notice--info" markdown="1">
**Sidebar: A One-Day AI-Driven Improvement Cycle (Example from `SparseIR.jl` v2.5.0)**

A recent episode from yesterday (December 30, 2026) illustrates how dramatically AI collaboration has compressed the loop from spotting an external scientific bottleneck to diagnosing, fixing, verifying, releasing, and notifying users.

While reading a paper by an MIT group on the Usadel equation ([`arXiv:2612.27507`](https://arxiv.org/abs/2612.27507)), I noticed they used an older version, [`SparseIR.jl`](https://github.com/SpM-lab/SparseIR.jl) v1.1.4, and reported roughly 100 seconds for high-precision IR basis initialization. Re-benchmarking their 60-basis setup single-threaded on an Apple M5 Max took roughly 17 seconds on v1.1.4, ~0.7 seconds on v1.2.1, and ~0.06 seconds on v2.4.0 (note that v1.1.4 and v2.4.0 switch internal working precision at different thresholds, so the ~270x ratio is not an equal-precision comparison; in a separate regime where both use double-double precision, the speedup is roughly 95x).

Investigating why the upstream [`Usadel.jl`](https://github.com/qnngroup/Usadel.jl) package had not migrated to v2 revealed that an internal `matrix_svd` API used in v1 had disappeared in v2. Within the same day, we added public support for `fit_matrix(sampling)` and `size(basis.u, 1)`, expanded tests and the [v1-to-v2 migration guide](https://spm-lab.github.io/SparseIR.jl/stable/migration/), merged [Issue #187](https://github.com/SpM-lab/SparseIR.jl/issues/187) / [PR #188](https://github.com/SpM-lab/SparseIR.jl/pull/188), [released v2.5.0](https://github.com/SpM-lab/SparseIR.jl/releases/tag/v2.5.0), and sent the paper's authors the updated benchmark numbers and migration instructions (whether the authors migrate on their side remains up to them).
</div>
