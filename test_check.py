"""Standard-library tests. All cache data is invented in a temporary home."""
from pathlib import Path
import tempfile, subprocess, unittest, os
from urllib.parse import urlencode

class Check(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.home = Path(temp.name)
        self.folder = self.home/'Library/Application Support/Claude/Cache/Cache_Data'
        self.folder.mkdir(parents=True)
        self.file = self.folder/'0123456789abcdef_0'

    def check(self, code=0, args=()):
        p = subprocess.run(['/bin/bash', str(Path(__file__).resolve().with_name('check.sh')), *args],
            env={'HOME':str(self.home),'PATH':'/usr/bin:/bin'},capture_output=True,text=True)
        self.assertEqual(p.returncode, code)
        for token in ['PRIVATE', 's-cdn.', str(self.home), 'abcdef_0']:
            self.assertNotIn(token,p.stdout+p.stderr)
        return p.stdout

    def fake(self, title, route='new'):
        url='https://s-cdn.anthropic.com/images/123.gif?'+urlencode(
            dict(t=title, S='PRIVATE',ui='PRIVATE',uu='PRIVATE',u='https://claude.ai/'+route))
        self.file.write_bytes(url.encode()+b'\x00HTTP/1.1 200 OK\x00Sift Science')

    def test_generic(self):
        self.fake('New session - Claude')
        before=self.file.read_bytes()
        out=self.check()
        for value in ('title: generic','categories: new','S,ui,uu','HTTP 200: yes','Sift Science: yes'):
            self.assertIn(value,out)
        self.assertEqual(before,self.file.read_bytes())

    def test_unknown(self):
        self.fake('PRIVATE new title','chat/PRIVATE')
        out=self.check()
        self.assertIn('title: unclassified',out)
        self.assertIn('chat path: yes',out)

    def test_no_match(self):
        self.file.write_bytes(b'PRIVATE')
        self.assertIn('matches: 0', self.check())

    def test_missing(self):
        self.folder.rmdir()
        self.check(2)

    def test_empty(self):
        self.assertIn('Inconclusive',self.check(2))

    def test_link(self):
        self.file.symlink_to(self.home/'PRIVATE')
        self.assertIn('Skipped: 1',self.check(2))

    def test_no_preview(self):
        self.fake('PRIVATE')
        self.check(255,('--show-title',))

    def test_unrecognised_route(self):
        self.fake('PRIVATE','PRIVATE')
        self.assertIn('categories: other',self.check())

    def test_multiple(self):
        self.fake('PRIVATE')
        self.file.write_bytes(self.file.read_bytes()*2)
        self.assertIn('matches: 2', self.check())

    def test_limit(self):
        self.fake('PRIVATE')
        self.file.write_bytes(b'x'*262144+self.file.read_bytes())
        self.assertIn('matches: 0', self.check())

    def test_parent_link(self):
        parent=self.folder.parent
        target=parent.rename(self.home/'PRIVATE')
        parent.symlink_to(target)
        self.check(2)

    def noindex(self):
        self.fake('New session - Claude')
        cache=self.folder.parent
        target=cache.rename(cache.with_name('Cache.noindex'))
        cache.symlink_to('Cache.noindex')
        return cache,target

    def test_noindex(self):
        self.noindex()
        self.assertIn('title: generic',self.check())

    def test_noindex_chain(self):
        cache,target=self.noindex()
        target.rename(cache.with_name('PRIVATE'))
        target.symlink_to('PRIVATE')
        self.check(2)

    def test_noindex_data_link(self):
        cache,target=self.noindex()
        data=target/'Cache_Data'
        data.rename(target/'PRIVATE')
        data.symlink_to('PRIVATE')
        self.check(2)

    def test_alternate_targets(self):
        cache,target=self.noindex()
        for value in (str(target),'../Claude/Cache.noindex','./Cache.noindex','Cache.noindex/'):
            cache.unlink()
            cache.symlink_to(value)
            self.check(2)

    def test_dangling_noindex(self):
        cache,target=self.noindex()
        target.rename(cache.with_name('PRIVATE'))
        self.check(2)

    def test_title_url(self):
        self.fake('https://claude.ai/chat/PRIVATE')
        self.assertIn('chat path: no',self.check())

    def test_fields(self):
        for suffix, expected in [('t=','blank'), ('ui=PRIVATE','absent')]:
            self.file.write_bytes(('https://s-cdn.anthropic.com/images/123.gif?'+suffix).encode())
            self.assertIn('title: '+expected,self.check())

    def test_other_host(self):
        self.file.write_bytes(b'https://example.org/images/123.gif?t=PRIVATE')
        self.assertIn('matches: 0', self.check())

    def test_empty_file(self):
        self.file.touch()
        self.assertIn('Skipped: 1', self.check(2))

if __name__ == '__main__':
    unittest.main()
