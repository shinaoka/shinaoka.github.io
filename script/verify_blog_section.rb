#!/usr/bin/env ruby
# frozen_string_literal: true

def assert(condition, message)
  return if condition

  warn "FAIL: #{message}"
  exit 1
end

site_root = File.expand_path("../_site", __dir__)

def read_file(path)
  File.read(path)
rescue Errno::ENOENT
  nil
end

index_html = read_file(File.join(site_root, "index.html"))
assert(index_html, "missing generated homepage")
assert(index_html.include?("/blog/"), "homepage should link to /blog/")
assert(index_html.include?(">Blog<") || index_html.include?("Blog"), "homepage should expose Blog navigation")
assert(
  index_html.include?('/docs/agentic-ai-coding-rust'),
  "homepage should promote agentic-ai-coding-rust"
)

agentic_page = File.join(site_root, "docs", "agentic-ai-coding-rust.html")
assert(File.exist?(agentic_page), "missing generated agentic-ai-coding-rust page")

blog_index = File.join(site_root, "blog", "index.html")
blog_html = read_file(blog_index)
assert(blog_html, "missing generated blog index page")
assert(blog_html.include?("/julia_spring_school_2026/"), "blog index should promote julia_spring_school_2026")
assert(blog_html.include?("/blog/matrix-encryption-setup-checklist-ja/"), "blog index should promote Matrix encryption guides")

software_html = read_file(File.join(site_root, "docs", "software.html"))
assert(software_html, "missing generated software page")
assert(software_html.include?("/blog/matrix-encryption-setup-checklist/"), "software page should link to Matrix encryption guides")

matrix_intro_html = read_file(File.join(site_root, "blog", "introduction-to-matrix-for-researchers-tired-of-slack", "index.html"))
assert(matrix_intro_html, "missing generated English Matrix introduction")
assert(matrix_intro_html.include?("/blog/matrix-encryption-setup-checklist/"), "Matrix introduction should link to setup checklist")

teaching_html = read_file(File.join(site_root, "docs", "teaching.html"))
assert(teaching_html, "missing generated teaching page")
assert(teaching_html.include?("/julia_spring_school_2026/"), "teaching page should link to julia_spring_school_2026")

expected_blog_pages = [
  "on-julias-future-developer-experience-in-the-era-of-generative-ai",
  "julia-no-ikirumichi",
  "why-i-migrated-from-cpp-to-rust-development-experience-in-the-age-of-generative-ai",
  "naze-cpp-kara-rust-he-ikoushitaka",
  "cpp-wo-tsukatta-suuchikeisan-library",
  "introduction-to-matrix-for-researchers-tired-of-slack",
  "slack-ni-tsukareta-kenkyusha-no-tame-no-matrix-nyumon",
  "matrix-encryption-setup-checklist-ja",
  "matrix-encryption-setup-checklist",
  "matrix-encryption-safety-recovery-checklist-ja",
  "matrix-encryption-safety-recovery-checklist",
  "agentic-ai-to-rust-de-kagakugijutsukeisan-1nen-ja",
  "one-year-of-scientific-computing-with-agentic-ai-and-rust",
  "agentic-ai-and-rust-scientific-computing-one-year-zh"
]

expected_blog_pages.each do |slug|
  assert(
    File.exist?(File.join(site_root, "blog", slug, "index.html")),
    "missing generated blog article page for #{slug}"
  )
end

[
  "agentic-ai-to-rust-de-kagakugijutsukeisan-1nen-ja",
  "one-year-of-scientific-computing-with-agentic-ai-and-rust",
  "agentic-ai-and-rust-scientific-computing-one-year-zh"
].each do |slug|
  article_html = read_file(File.join(site_root, "blog", slug, "index.html"))
  assert(article_html, "missing generated HTML for #{slug}")
  lang_pos = article_html.index("page__lang-switcher")
  toc_pos = article_html.index('<nav class="toc">')
  assert(lang_pos && toc_pos && lang_pos < toc_pos, "language switcher should appear above TOC for #{slug}")
end

puts "verify_blog_section: OK"
