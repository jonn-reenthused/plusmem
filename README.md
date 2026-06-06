# PlusMem

RE:Enthused/Tonsomo Entertainment/Johnny Blanchard

A memory test for the CPC Plus/GX4000 systems

This is a fairly simple memory tester for the Amstrad CPC+/GX4000.  It will recognise 64K, 128K and 256K and walk through the relevant banks performing different standard tests.

The big caveat is it can't test the &8000-&BFFF range, I tried to make a relocator but just couldn't get it working.  I guess you can assume that if the cart doesn't run at all then that's probably where the issue is?  Or someone better at assembler can fix it.

This does rely on some of the utilities I was making for my CeePCee SDK, notably the cart packer, but that's stalled and not ready for any kind of release, but there's plenty of other utils and information for making an actual cart anyway if you do want to rebuild it.

Also, this uses SJASMPLUS, so you'll need that if you want to build.

I originally started writing this as another sample for CeePCee but quickly realised i'd have to rewrite quite a lot of how I was doing stacks and stuff because it was designed to make games and not utilities like this, it wasn't worth it so I reverted to just doing straight Z80 assembler.