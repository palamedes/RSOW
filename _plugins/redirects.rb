# Turns each entry in _data/redirects.yml (old path => new path) into a small
# page at the old path, using the redirect layout: an instant meta refresh plus
# a canonical link, which Google treats as a permanent redirect. GitHub Pages
# can't send real 301s, so this is the closest thing.
#
# The build warns about an entry whose old path is already a real page (the
# redirect would hide it) or whose new path doesn't exist.
module RSOW
  class RedirectsGenerator < Jekyll::Generator
    safe true
    priority :lowest # after jekyll-archives has made the tag and category pages

    def generate(site)
      redirects = site.data["redirects"] || {}
      return if redirects.empty?

      base = site.config["url"].to_s
      by_url = {}
      site.collections.each_value { |c| c.docs.each { |d| by_url[d.url] = d } }
      site.pages.each { |p| by_url[p.url] = p }

      redirects.each do |from, to|
        from = "/#{from.to_s.sub(%r{\A/}, '').sub(%r{/\z}, '')}/"
        to = to.to_s

        if by_url.key?(from)
          Jekyll.logger.warn "Redirects:", "#{from} is a real page; not redirecting it (remove it from _data/redirects.yml)"
          next
        end

        target = nil
        if to.start_with?("/")
          target = by_url[to]
          Jekyll.logger.warn "Redirects:", "#{from} points at #{to}, which doesn't exist" unless target
        end

        name = target && target.data["title"]
        name = nil if name.to_s.strip.empty?
        page = Jekyll::PageWithoutAFile.new(site, site.source, from.sub(%r{\A/}, ""), "index.html")
        page.data.merge!(
          "layout" => "redirect",
          "redirect_to" => to.start_with?("/") ? base + to : to,
          "title" => name ? "Moved: #{name}" : "This page moved",
          "link_text" => name ? "Go to “#{name}”" : "Go to its new address",
          "sitemap" => false
        )
        site.pages << page
        by_url[from] = page
      end
    end
  end
end
