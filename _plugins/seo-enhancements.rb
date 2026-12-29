# frozen_string_literal: true

require 'json'

# Run after ALL generators (including jekyll-paginate at :lowest and jekyll-archives)
# and before sitemap.xml and HTML pages are rendered.
Jekyll::Hooks.register :site, :pre_render do |site|
  site_title = site.config['title'] || ''

  site.pages.each do |page|
    if page.pager && page.pager.page > 1
      page.data['sitemap'] = false
      page.data['robots'] = 'noindex, follow'
    elsif page.data['layout'] == 'category'
      cat_title = page.respond_to?(:title) ? page.title : page.data['title']
      count = page.respond_to?(:posts) ? Array(page.posts).size : Array(page.data['posts']).size
      page.data['description'] ||= "#{site_title} 博客「#{cat_title}」分类下的全部技术文章汇总，共 #{count} 篇原创内容。"
    elsif page.data['layout'] == 'tag'
      tag_title = page.respond_to?(:title) ? page.title : page.data['title']
      count = page.respond_to?(:posts) ? Array(page.posts).size : Array(page.data['posts']).size
      page.data['description'] ||= "#{site_title} 博客带有「#{tag_title}」标签的技术文章汇总，共 #{count} 篇。"
      page.data['sitemap'] = false
      page.data['robots'] = 'noindex, follow'
    end
  end
end

Jekyll::Hooks.register :posts, :post_render do |post|
  next unless post.output && !post.output.empty?

  site = post.site
  site_url = site.config['url'].to_s.sub(%r{/$}, '')
  baseurl = site.config['baseurl'].to_s
  social_img = site.config['social_preview_image'].to_s.strip

  resolved_img =
    if social_img.empty?
      nil
    elsif social_img.include?('://')
      social_img
    else
      path = social_img.start_with?('/') ? social_img : "/#{social_img}"
      "#{site_url}#{baseurl}#{path}"
    end

  plain_text = post.content.to_s
    .gsub(%r{<script\b[^>]*>.*?</script>}mi, ' ')
    .gsub(%r{<style\b[^>]*>.*?</style>}mi, ' ')
    .gsub(%r{<[^>]+>}, ' ')
  word_count = plain_text.scan(/[\p{Han}]|[A-Za-z0-9_]+/).size

  categories = Array(post.data['categories'])
  tags = Array(post.data['tags'])
  lang = site.config['lang'] || 'zh-CN'

  post.output = post.output.gsub(%r{<script type="application/ld\+json">\s*(\{.*?\})\s*</script>}m) do |match|
    json_str = Regexp.last_match(1)
    begin
      data = JSON.parse(json_str)
    rescue JSON::ParserError
      next match
    end

    next match unless data['@type'] == 'BlogPosting'

    data['image'] = resolved_img if (!data.key?('image') || data['image'].nil?) && resolved_img
    data['inLanguage'] = lang
    data['articleSection'] = categories.first unless categories.empty?
    data['keywords'] = tags.join(', ') unless tags.empty?
    data['wordCount'] = word_count

    %(<script type="application/ld+json">\n#{JSON.generate(data)}</script>)
  end
end
