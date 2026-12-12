#define STB_IMAGE_IMPLEMENTATION
#define STB_IMAGE_WRITE_IMPLEMENTATION
#include "stb_image.h"
#include "stb_image_write.h"
#include <cmath>
#include <vector>

int main() {
    int w, h, c;
    unsigned char* img = stbi_load("in.jpg", &w, &h, &c, 1);  // force grayscale
    if (!img) return 1;

    std::vector<unsigned char> out(w * h, 0);
    const int gx[9] = {-1,0,1, -2,0,2, -1,0,1};
    const int gy[9] = {-1,-2,-1, 0,0,0, 1,2,1};

    for (int y = 1; y < h - 1; ++y)
        for (int x = 1; x < w - 1; ++x) {
            int sx = 0, sy = 0;
            for (int ky = -1; ky <= 1; ++ky)
                for (int kx = -1; kx <= 1; ++kx) {
                    int p = img[(y + ky) * w + (x + kx)];
                    int k = (ky + 1) * 3 + (kx + 1);
                    sx += gx[k] * p;
                    sy += gy[k] * p;
                }
            int mag = static_cast<int>(std::sqrt(double(sx * sx + sy * sy)));
            out[y * w + x] = mag > 255 ? 255 : mag;
        }

    stbi_write_png("edges.png", w, h, 1, out.data(), w);
    stbi_image_free(img);
}
