#include <opencv2/opencv.hpp>

int main() {
    cv::Mat src = cv::imread("in.jpg", cv::IMREAD_GRAYSCALE);
    if (src.empty()) return 1;

    cv::Mat blurred, edges;
    cv::GaussianBlur(src, blurred, {5, 5}, 1.4);
    cv::Canny(blurred, edges, 50, 150);   // low/high hysteresis thresholds

    cv::imwrite("edges.png", edges);
}
