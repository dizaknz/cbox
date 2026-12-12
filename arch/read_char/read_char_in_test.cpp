#include <iostream>
#include <array>
#include <list>
#include <memory_resource>

int main() {
    // Create a local stack buffer to satisfy initial node allocations.
    std::array<std::byte, 1024> stack_buffer{};

    // Wrap it in a monotonic buffer resource (bump allocator)
    // If the history exceeds 1024 bytes, it seamlessly scales up using heap fallback.
    std::pmr::monotonic_buffer_resource mem_pool(stack_buffer.data(), stack_buffer.size());

    // Instantiate a standard PMR list using our memory pool tracking allocator.
    std::pmr::list<char> history(&mem_pool);

    std::cout << "Enter lowercase characters (press 'e' to exit):\n";

    char ch;
    while (std::cin >> ch) {
        // Appends safely via value semantics. The memory footprint adapts automatically.
        history.push_back(ch);

        if (ch == 'h') {
            std::cout << "Hello World\n";
        } 
        else if (ch == 'g') {
            std::cout << "Goodbye World\n";
        } 
        else if (ch == 'x') {
            for (int i = 1; i <= 10; ++i) {
                std::cout << i << ": Hello World\n";
            }
        } 
        else if (ch == 'e') {
            std::cout << "Characters entered: ";
            for (char elem : history) {
                std::cout << elem;
            }
            std::cout << '\n';
            break;
        }
    }

    // Memory cleanup is automatic when stack_buffer and mem_pool go out of scope.
    return 0; 
}

/** 
  Use cases
    • Short-lived, local containers: Creating a vector, string, or map inside a function to do heavy processing, and throwing it away immediately when the function exits.
    • Node-based containers: Containers like std::pmr::map, std::pmr::unordered_map, or std::pmr::list benefit massively because they normally trigger an expensive dynamic heap allocation for every single element inserted.
    • Game Loops / Frame Allocators: Allocating state/entities that only need to live for the duration of a single video game frame, then wiping the entire pool clean before the next frame starts.
*/
