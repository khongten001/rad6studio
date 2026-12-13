// AndroidDemoCpp.cpp - an Android program written in C++Builder 6's C++, built by RAD Studio's own C++ front end.
//
// It is a plain hand-written C++ program (no .dfm): main() builds its form and a few labels in code, and the labels say
// what the C++ features below it did. Everything here is the subset RAD Studio's Android C++ front end accepts: single
// inheritance, a pure-virtual method (an interface), pointers with new/delete, an enum, String, and a fixed member
// operator overload. The source of the program IS the demo.

// a class with a pure-virtual method - '= 0' makes it abstract, and area() is overridden below
class Shape {
public:
  virtual int area() = 0;
};

class Rect : public Shape {
public:
  int w;
  int h;
  Rect(int aw, int ah) { w = aw; h = ah; }
  int area() { return w * h; }
};

class Circle : public Shape {
public:
  int r;
  Circle(int ar) { r = ar; }
  int area() { return 3 * r * r; }
};

// a class with fixed member operator overloads (each returns a basic type, as the front end supports)
class Vec {
public:
  int x;
  Vec(int ax) { x = ax; }
  int operator+(Vec o) { return x + o.x; }
  int operator==(Vec o) { return x == o.x; }
};

enum Color { Red, Green, Blue };

int main() {
  TForm *form = new TForm((TComponent *)0);
  form->Caption = "C++ Android Demo";
  form->Width = 360;
  form->Height = 380;

  TLabel *title = new TLabel(form);
  title->Parent = form;
  title->Left = 16; title->Top = 12; title->Width = 328; title->Height = 28;
  title->Caption = "C++ on Android";

  // inheritance + a pure-virtual method, called through a base pointer (virtual dispatch)
  Shape *rect = new Rect(3, 4);
  Shape *circ = new Circle(3);
  TLabel *l1 = new TLabel(form);
  l1->Parent = form;
  l1->Left = 16; l1->Top = 56; l1->Width = 328; l1->Height = 44;
  if (circ->area() > rect->area()) {
    l1->Caption = "Inheritance + pure virtual: Circle(3) beats Rect(3x4)";
  } else {
    l1->Caption = "Inheritance + pure virtual: Rect(3x4) beats Circle(3)";
  }

  // String - joined with +
  TLabel *l2 = new TLabel(form);
  l2->Parent = form;
  l2->Left = 16; l2->Top = 108; l2->Width = 328; l2->Height = 28;
  l2->Caption = "String: Hello, " + "C++ on Android!";

  // an enum, compared to select the text
  Color colour = Green;
  TLabel *l3 = new TLabel(form);
  l3->Parent = form;
  l3->Left = 16; l3->Top = 148; l3->Width = 328; l3->Height = 28;
  if (colour == Green) {
    l3->Caption = "Enum: the chosen colour is Green";
  } else {
    l3->Caption = "Enum: the chosen colour is not Green";
  }

  // fixed operator overloads: a == b and (a + b) == 6
  Vec a(3);
  Vec b(3);
  TLabel *l4 = new TLabel(form);
  l4->Parent = form;
  l4->Left = 16; l4->Top = 188; l4->Width = 328; l4->Height = 44;
  if (a == b) {
    if ((a + b) == 6) {
      l4->Caption = "Operators: Vec(3) == Vec(3) and Vec(3) + Vec(3) == 6";
    } else {
      l4->Caption = "Operators: equal, but the sum is off";
    }
  } else {
    l4->Caption = "Operators: the two Vecs differ";
  }

  // pointers: built with new, freed with delete (the destructor runs; the collector then reclaims the memory)
  delete rect;
  delete circ;
  TLabel *l5 = new TLabel(form);
  l5->Parent = form;
  l5->Left = 16; l5->Top = 244; l5->Width = 328; l5->Height = 44;
  l5->Caption = "Pointers: objects made with new and freed with delete";

  form->Show();
  return 0;
}
