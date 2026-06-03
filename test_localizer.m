clc;
clear;

% This script is for testing purposes and for finding the accuracy of the 
% barcodes using Jaccard.

    image = imread('MeunBC2.jpg');
    
    target_size = [480 640];
    if size(image, [1 2]) ~= target_size;
        image = imresize(image,target_size);
    end
    image_gray = im2gray(image);
    ground_truth = similarity(image);
    smoothed_img = imgaussfilt(image_gray, 0.3);

    [mag, dir] = imgradient(smoothed_img);
    binary_img = mag > 245;

    [height, width] = size(binary_img);
    max_distance = width;
    for i = 1:height
        white_pixels = find(binary_img(i, :) == 1);
        if ~isempty(white_pixels)
            test = white_pixels(end) - white_pixels(1)
            if test > max_distance
                binary_img(i, :) = 0;
            end
        end
    end

    binary_img = imclose(binary_img, strel('disk', 6));
    
    max_bar_width = max(max(bwlabel(binary_img)));
    dilation_size = 15;
    dilation_struct = strel('square', dilation_size);
    binary_img = imdilate(binary_img, dilation_struct);
    
    erosion_size = round(max_bar_width / 4);
    erosion_struct = strel('square', erosion_size);
    binary_img = imerode(binary_img, erosion_struct);
    
    labeled_img = logical(binary_img);
    stats = regionprops(labeled_img, 'Area', 'BoundingBox');
    
    barcode_segments = {};
    min_area = max([stats.Area]) / 2;
    
    for i = 1:numel(stats)
        if stats(i).Area > min_area
            barcode_segments{end+1} = stats(i).BoundingBox;
        end
    end

    figure;
    imshow(image);
    hold on;

    binary_barcode_img = zeros(size(labeled_img));

    for i = 1:numel(barcode_segments)
        bbox = round(barcode_segments{i});
        xmin = max(1, bbox(1));
        xmax = min(size(image_gray, 2), bbox(1) + bbox(3) - 1);
        ymin = max(1, bbox(2));
        ymax = min(size(image_gray, 1), bbox(2) + bbox(4) - 1);
        binary_barcode_img(ymin:ymax, xmin:xmax) = 1;
    end

    similar_grade = jaccard(logical(binary_barcode_img), ground_truth);
    
    for i = 1:numel(barcode_segments)
        bbox = barcode_segments{i};
        rectangle('Position', bbox, 'EdgeColor', 'r', 'LineWidth', 2);
    end
    
    hold off;