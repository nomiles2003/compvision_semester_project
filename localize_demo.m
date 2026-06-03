function localize_demo(img)
    image = imread(img);

    % Rescale image if necessary
    target_size = [480 640];
    if size(image, [1 2]) ~= target_size;
        image = imresize(image,target_size);
    end

    image_gray = im2gray(image);

    % Apply Gaussian smoothing to reduce noise
    smoothed_img = imgaussfilt(image_gray, 0.3);

    [mag, dir] = imgradient(smoothed_img);
    binary_img = mag > 245;
    
    % Perform horizontal scan for barcode segments
    [height, width] = size(binary_img);
    max_distance = width;
    for i = 1:height
        white_pixels = find(binary_img(i, :) == 1);
        if ~isempty(white_pixels)
            test = white_pixels(end) - white_pixels(1)
            if test > max_distance
                binary_img(i, :) = 0; % Remove pixels with inappropriate distance
            end
        end
    end

    % Perform morphological closing to fill gaps
    binary_img = imclose(binary_img, strel('disk', 6));
    
    % Perform morphological dilation
    max_bar_width = max(max(bwlabel(binary_img))); % Assume largest object is a barcode
    dilation_size = 15;
    dilation_struct = strel('square', dilation_size);
    binary_img = imdilate(binary_img, dilation_struct);
    
    % Perform morphological erosion
    erosion_size = round(max_bar_width / 4);
    erosion_struct = strel('square', erosion_size);
    binary_img = imerode(binary_img, erosion_struct);
    
    % Find connected components
    labeled_img = logical(binary_img);
    stats = regionprops(labeled_img, 'Area', 'BoundingBox');
    
    % Initialize variables for barcode segments
    barcode_segments = {};
    min_area = max([stats.Area]) / 2;
    
    % Iterate over objects and classify as barcode segments or discard
    for i = 1:numel(stats)
        if stats(i).Area > min_area
            barcode_segments{end+1} = stats(i).BoundingBox;
        end
    end

    subplot(1,5,5)
    imshow(image);
    title('Localized barcode')
    hold on;

    binary_barcode_img = zeros(size(labeled_img));

    % Loop through each bounding box and set the corresponding region to 1
    for i = 1:numel(barcode_segments)
        bbox = round(barcode_segments{i});
        xmin = max(1, bbox(1));
        xmax = min(size(image_gray, 2), bbox(1) + bbox(3) - 1);
        ymin = max(1, bbox(2));
        ymax = min(size(image_gray, 1), bbox(2) + bbox(4) - 1);
        
        % Set the region within the bounding box to 1
        binary_barcode_img(ymin:ymax, xmin:xmax) = 1;
    end
    
    % Loop through each bounding box and draw it on the original image
    for i = 1:numel(barcode_segments)
        bbox = barcode_segments{i};
        rectangle('Position', bbox, 'EdgeColor', 'r', 'LineWidth', 2);
    end
    
    hold off;

    subplot(1,5,1)
    imshow(image)
    title('Original')
    subplot(1,5,2)
    imshow(uint8(mag))
    title('Gradient Magnitude')
    subplot(1,5,3)
    imshow(labeled_img)
    title('Morphological Operation')
    subplot(1,5,4)
    imshow(logical(binary_barcode_img))
    title('Binary Boounding Box')
end

