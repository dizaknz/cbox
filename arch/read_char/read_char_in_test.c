#include <stdio.h>
#include <stdlib.h>

// Define the node structure for the linked list
typedef struct Node {
    char data;
    struct Node* next;
} Node;

// Function to append a character to the end of the linked list
void appendNode(Node** head, Node** tail, char val) {
    Node* newNode = (Node*)malloc(sizeof(Node));
    if (newNode == NULL) {
        printf("Memory allocation failed!\n");
        return;
    }
    newNode->data = val;
    newNode->next = NULL;

    if (*head == NULL) {
        // init list
        *head = newNode;
        *tail = newNode;
    } else {
        // insert entry at tail
        (*tail)->next = newNode;
        *tail = newNode;
    }
}

// Function to print and free the linked list
void printAndFreeList(Node* head) {
    printf("Characters entered: ");
    Node* current = head;
    while (current != NULL) {
        printf("%c", current->data);
        Node* temp = current;
        current = current->next;
        free(temp); // Clean up memory as we go
    }
    printf("\n");
}

int main() {
    Node* head = NULL;
    Node* tail = NULL;
    char ch;

    printf("Enter lowercase characters (press 'e' to exit):\n");

    while (1) {
        // Read character from keyboard
        ch = getchar();

        // Skip newline characters from pressing Enter
        if (ch == '\n') {
            continue;
        }

        // Store every valid read character into the linked list
        appendNode(&head, &tail, ch);

        // Handle specific character choices
        if (ch == 'h') {
            printf("Hello World\n");
        } 
        else if (ch == 'g') {
            printf("Goodbye World\n");
        } 
        else if (ch == 'x') {
            for (int i = 1; i <= 10; i++) {
                printf("%d: Hello World\n", i);
            }
        } 
        else if (ch == 'e') {
            // Display history and exit
            printAndFreeList(head);
            break;
        }
        // For any other character, the loop naturally continues to the next character
    }

    return 0;
}

