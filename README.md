# Portal

Stuart Rankin\
30 November 2026

## Summary
Program that loads images or video files or live video internally. These are not directly visible to the user. Portal will then allow the user to create "portal windows" in which different parts of the image may be seen. The windows can be moved around and resized to see different parts of the image.

### Rationale
I recall seeing a Apple demo several decades ago running on an early Mac computer. It has an animated character flying between windows. It was interesting and I wanted to duplicate it.

### Use Case
For me, the use case was working with a paradigm shift for viewing imagery. Rather than seeing the entire image/video at once, Portal shows only parts. This begs the question - what is the practical use here? Right now, the only practical use was the exercise in designing the app.

## Theory of Operation
The image and/or video (live or otherwise) is loaded into memory. Each portal window opened by the user will correspond to a physical location in the image. That portion of the image is then copied to the portal window.

## Input
### Images
Still images were the test of the theory and worked well. Here is an example of a very large astronomical image seen through three portal windows:

https://github.com/user-attachments/assets/49dd0bad-6287-4653-a375-62edf458f496

### Live View
The computer's camera is used to capture a live view and conceptually, it works the same as the image does (only with constantly changing imagery).

https://github.com/user-attachments/assets/8b54f0a6-95d6-4f38-a11e-613dd3bdfecb

### Video/Movie View
The user can also ask Portal to render a video real-time internally, and allow portal windows to view different spots of each frame as it plays.

https://github.com/user-attachments/assets/a72ab1de-fbae-476c-a108-55cf72cf7386





