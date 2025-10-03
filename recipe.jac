# fin_coach.jac -> fin_recipe.jac
# RecipeGen — a JacLang CLI recipe generator built with byllm
#
# Features:
# - User supplies a list of ingredients (category:amount style)
# - The walker sends a clear prompt to an LLM to generate a recipe using only
#   the provided ingredients where possible and to suggest simple substitutions
# - Outputs structured fields: title, cuisine (or category), and recipe_body
# - All code is Jac 2.1-compatible (no Python-only constructs)

import from byllm { Model }

glob llm = Model(model_name="openai/gpt-4o-mini");

# Node representing a recipe request: the raw serialized ingredients string
node RecipeRequest {
    has ingredients_serial: str;
    has notes: str; # optional user notes or dietary constraints
    can prepare with RecipeWalker entry {
        visitor.data["ingredients_serial"] = self.ingredients_serial;
        visitor.data["notes"] = self.notes;
    }
}

# Structured response the walker will return
obj RecipeOutput {
    has title: str;
    has cuisine: str;
    has recipe_body: str;
}

walker RecipeWalker {
    has data: dict[str, str] = {};

    can start with `root entry {
        visit [-->(`?RecipeRequest)];
    }
      """Act as a professional recipe creator. 
    Respond naturally in clear, easy-to-follow language.

    Fields:
    - title: A catchy recipe name based on the ingredients.
    - cuisine: Suggest a cuisine type that fits the recipe.
    - recipe_body: Provide a full recipe with steps, using the provided ingredients.

    Rules:
    - Return only these fields.
    - Add extra text, disclaimers, or formatting.
    """

    def get_recipe(data: dict[str, str]) -> RecipeOutput by llm();
}

with entry {
    print("Welcome to RecipeGen — generate recipes from the ingredients you have.");
    print("Guidance: Enter ingredients one per line in the format Ingredient:Quantity (example: Sugar:100g).");
    print("When finished listing ingredients, press Enter on an empty line to continue.");

    while (True) {
        # Collect ingredients
        print("Enter ingredients (Ingredient:Quantity), one per line. Press Enter on an empty line when done.");
        ingredients = [];

        while (True) {
            line = input("");
            if (line == "") {
                break;
            }

            # Validate format contains ':'
            if (":" not in line) {
                print("Invalid format. Use Ingredient:Quantity (e.g., Tomato:2 or Flour:200g). Try again or press Enter to finish.");
                continue;
            }

            # Basic parsing; do not crash on malformed values
            parts = line.split(":", 1);
            name = parts[0].strip();
            qty = parts[1].strip();

            if (name == "" or qty == "") {
                print("Both ingredient name and quantity are required. Try again.");
                continue;
            }

            ingredients += [name + ":" + qty];
        }

        if (len(ingredients) == 0) {
            print("No ingredients entered. Type 'exit' to quit or press Enter to try again.");
            tmp = input("");
            if (tmp.lower() == "exit" or tmp.lower() == "quit") {
                print("Goodbye — happy cooking!");
                break;
            } else {
                continue;
            }
        }

        # Optional notes (dietary constraints, appliance limits, spice level)
        print("Optional: enter any notes or dietary constraints (e.g., vegetarian, no dairy). Press Enter to skip.");
        notes_input = input("");
        notes = notes_input;

        # Build serialized ingredients string
        ingredients_serial = "";
        for i = 0 to i < len(ingredients) by i += 1 {
            if (ingredients_serial == "") {
                ingredients_serial = ingredients[i];
            } else {
                ingredients_serial = ingredients_serial + ";" + ingredients[i];
            }
        }

        # Create node and invoke walker
        root ++> RecipeRequest(ingredients_serial=ingredients_serial, notes=notes);
        agent = RecipeWalker() spawn root;

        let result = agent.get_recipe(agent.data);

        if (result != None) {
            print("========================================");
            print("Cuisine/Category:", result.cuisine);
            print("Title:", result.title);
            print("========================================");
            print(result.recipe_body);
            print("Note: This recipe is generated for inspiration and educational use. Not medical or tailored dietary advice.");
        } else {
            print("Sorry, could not generate a recipe at this time.");
        }

        # Ask to run again
        print("Would you like to enter a new ingredient list? (yes/no): ");
        again = input("");
        if (again.lower() not in ["yes", "y"]) {
            print("Thanks for using RecipeGen. Bon appétit!");
            break;
        }
    }
}


