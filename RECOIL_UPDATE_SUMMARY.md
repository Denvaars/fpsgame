# Smart Recovery System

## How It Works:
1. Captures camera position when you start shooting
2. Recoil kicks camera up
3. You can manually pull down to compensate
4. Recovery calculates: current_position - original_position
5. Only recovers if camera is still ABOVE original
6. Stops when camera returns to original position

## Result:
- Recovery respects your manual control
- Won't drag camera below starting point
- Feels natural and responsive
