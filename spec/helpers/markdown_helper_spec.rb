require 'rails_helper'

RSpec.describe MarkdownHelper, type: :helper do
  describe '#markdown(text)' do
    it 'html_safeな文字列を返すこと' do
      expect(helper.markdown('本文')).to be_html_safe
    end

    it '改行を<br>に変換すること' do
      expect(helper.markdown("1行目\n2行目")).to match(%r{1行目<br ?/?>\s*2行目})
    end

    it 'コードブロックを専用のクラス付きで、エスケープして表示すること' do
      html = helper.markdown("```ruby\nputs '<b>' if 1 < 2\n```")
      expect(html).to include("<pre class='code-block'><code>")
      expect(html).to include('puts &#39;&lt;b&gt;&#39; if 1 &lt; 2')
    end

    it 'インラインコードを専用のクラス付きで、エスケープして表示すること' do
      expect(helper.markdown('`<br>`')).to include("<code class='inline-code'>&lt;br&gt;</code>")
    end

    it '取り消し線を変換すること' do
      expect(helper.markdown('~~削除~~')).to include('<del>削除</del>')
    end

    it 'URLを別タブで開くリンクに変換すること' do
      link = Capybara.string(helper.markdown('https://example.com')).find('a')
      expect(link[:href]).to eq('https://example.com')
      expect(link[:target]).to eq('_blank')
      expect(link[:rel]).to eq('nofollow')
    end

    it '本文中のHTMLタグを取り除くこと' do
      expect(helper.markdown('<script>alert(1)</script>')).not_to include('<script>')
    end
  end
end
