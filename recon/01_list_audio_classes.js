'use strict';

const cls = ObjC.classes.ICAudioBarView;
if (!cls) {
    console.log('[!] ICAudioBarView not loaded yet');
} else {
    let dumped = false;

    function dumpTree(view, depth, maxDepth) {
        if (depth > maxDepth) return;
        const pad = '  '.repeat(depth);
        let extra = '';
        if (view.$className.indexOf('Label') !== -1) {
            try { extra = ' text="' + (view.text() || '') + '"'; } catch (e) {}
        }
        if (view.$className.indexOf('Button') !== -1) {
            try {
                const t = view.titleLabel();
                if (t && !t.handle.isNull()) extra = ' btnTitle="' + (t.text() || '') + '"';
            } catch (e) {}
        }
        console.log(`${pad}${view.$className} frame=${view.frame().toString()}${extra}`);
        const subs = view.subviews();
        for (let i = 0; i < subs.count(); i++) {
            dumpTree(subs.objectAtIndex_(i), depth + 1, maxDepth);
        }
    }

    Interceptor.attach(cls['- layoutSubviews'].implementation, {
        onEnter(args) { this.selfPtr = args[0]; },
        onLeave(retval) {
            if (dumped) return;
            const self = new ObjC.Object(this.selfPtr);
            const win = self.window();
            if (!win || win.handle.isNull()) return;
            const fstr = self.frame().toString();
            if (fstr === '0,0,0,0' || fstr.startsWith('0,0,0,')) return;
            dumped = true;

            console.log('\n========== ICAudioBarView ==========');
            console.log('frame: ' + fstr);

            console.log('\n[*] Superview chain:');
            let v = self.superview();
            let d = 1;
            while (v && !v.handle.isNull() && d < 10) {
                console.log(`  super[${d}]: ${v.$className} frame=${v.frame().toString()}`);
                v = v.superview();
                d++;
            }

            console.log('\n[*] Subview tree:');
            dumpTree(self, 0, 4);

            console.log('\n[*] All methods (incl inherited from ICAudioBarView only):');
            cls.$ownMethods.forEach(m => console.log('  ' + m));

            console.log('====================================\n');
        }
    });
    console.log('[+] Hook installed. Open the note containing the Playboi Carti audio.');
}