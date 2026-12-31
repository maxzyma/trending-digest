#!/usr/bin/env ruby
# frozen_string_literal: true

# Validate the public source catalog and warn about undated legacy posts.

require 'yaml'
require 'date'

ROOT = File.expand_path('..', __dir__)
errors = []

def load_yaml(path)
  YAML.safe_load(File.read(path), permitted_classes: [Date, Time], aliases: true)
rescue StandardError => e
  abort("[validate-site] YAML 解析失败: #{path}: #{e.message}")
end

# ── SC-21：SourceCard 必填字段（key/title/summary/entry_url/kind 全 NOT NULL；kind 枚举） ──
sources_path = File.join(ROOT, '_data', 'sources.yml')
errors << "_data/sources.yml 缺失" unless File.exist?(sources_path)
if File.exist?(sources_path)
  cards = load_yaml(sources_path) || []
  errors << "_data/sources.yml 应为非空列表" unless cards.is_a?(Array) && !cards.empty?
  required = %w[key title summary entry_url kind]
  valid_kinds = %w[same-repo proxied]
  keys_seen = {}
  Array(cards).each_with_index do |card, i|
    unless card.is_a?(Hash)
      errors << "SourceCard[#{i}] 非法（应为对象）"
      next
    end
    required.each do |field|
      errors << "SourceCard[#{i}](#{card['key'] || '?'}) 缺必填字段 #{field}" if card[field].to_s.strip.empty?
    end
    unless valid_kinds.include?(card['kind'].to_s)
      errors << "SourceCard[#{i}](#{card['key'] || '?'}) kind 非法：#{card['kind'].inspect}（须 ∈ #{valid_kinds}）"
    end
    if card['key']
      errors << "SourceCard key 重复：#{card['key']}" if keys_seen[card['key']]
      keys_seen[card['key']] = true
    end
  end
end

# ── SC-22（非致命）：同仓小源 digest 缺 published_at 排序键 → stderr 告警但不阻断 ──
Dir.glob(File.join(ROOT, 'sources', '*', 'posts')).sort.each do |posts_dir|
  next unless Dir.exist?(posts_dir)

  Dir.glob(File.join(posts_dir, '**', '*.md')).sort.each do |md|
    front = File.read(md)[/\A---\s*\n(.*?)\n---\s*\n/m, 1]
    next unless front
    meta = begin
      YAML.safe_load(front, permitted_classes: [Date, Time]) || {}
    rescue StandardError
      next # front matter 解析问题不在本非致命扫描职责内
    end
    if meta['published_at'].to_s.strip.empty?
      warn "[validate-site][WARN] digest 缺 published_at 排序键，最新流将跳过：#{md.sub(ROOT + '/', '')}"
    end
  end
end

if errors.empty?
  puts '[validate-site] OK'
  exit 0
else
  warn '[validate-site] archive validation failed'
  errors.each { |e| warn "  - #{e}" }
  exit 1
end
