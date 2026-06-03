function bw = similarity(image)
    imshow(image)

    h = drawfreehand;

    bw = createMask(h);
end

