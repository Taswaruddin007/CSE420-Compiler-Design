%{

#include "symbol_table.h"

#define YYSTYPE symbol_info*

extern FILE *yyin;
int yyparse(void);
int yylex(void); 
extern YYSTYPE yylval;




int lines = 1;
int errors = 0; //new line

ofstream outlog;
ofstream errorlog; //new line

symbol_table *st = NULL;          // MODIFIED: global symbol table
string curr_type;                          // for var_declaration
string curr_func_name = ""; // NEW: To temporarily hold the function name
vector<pair<string, int>> decl_vars;       // name + size (-1 = var)
vector<pair<string, string>> pending_params; // NEW: {name, type} for function parameters

//new function 
void print_error(string msg) {
    errorlog << "At line no: " << lines << " " << msg << endl << endl;
	outlog << "At line no: " << lines << " " << msg << endl << endl;
    errors++;
}

void yyerror(char *s)
{
    outlog << "At line " << lines << " " << s << endl << endl;
}

bool is_zero_literal(const string& text) {
	char *endptr = NULL;
	double value = strtod(text.c_str(), &endptr);
	return endptr != text.c_str() && *endptr == '\0' && value == 0.0;
}

%}

%token IF ELSE FOR WHILE DO BREAK INT CHAR FLOAT DOUBLE VOID RETURN SWITCH CASE DEFAULT CONTINUE PRINTLN ADDOP MULOP INCOP DECOP RELOP ASSIGNOP LOGICOP NOT LPAREN RPAREN LCURL RCURL LTHIRD RTHIRD COMMA SEMICOLON CONST_INT CONST_FLOAT ID

%nonassoc LOWER_THAN_ELSE
%nonassoc ELSE

%%

start : program
	{
		outlog<<"At line no: "<<lines<<" start : program "<<endl<<endl;
		outlog<<"Symbol Table"<<endl<<endl;
		
		st->print_all_scopes(outlog);   
	}
	;

program : program unit
	{
		outlog<<"At line no: "<<lines<<" program : program unit "<<endl<<endl;
		outlog<<$1->get_name()+"\n"+$2->get_name()<<endl<<endl;
		
		$$ = new symbol_info($1->get_name()+"\n"+$2->get_name(),"program");
	}
	| unit
	{
		outlog<<"At line no: "<<lines<<" program : unit "<<endl<<endl;
		outlog<<$1->get_name()<<endl<<endl;
		
		$$ = new symbol_info($1->get_name(),"program");
	}
	;

unit : var_declaration
	 {
		outlog<<"At line no: "<<lines<<" unit : var_declaration "<<endl<<endl;
		outlog<<$1->get_name()<<endl<<endl;
		
		$$ = new symbol_info($1->get_name(),"unit");
	 }
     | func_definition
     {
		outlog<<"At line no: "<<lines<<" unit : func_definition "<<endl<<endl;
		outlog<<$1->get_name()<<endl<<endl;
		
		$$ = new symbol_info($1->get_name(),"unit");
	 }
     ;

func_definition : type_specifier ID LPAREN 
		{ //new modified block
			curr_func_name = $2->get_name(); 
		} 
		parameter_list RPAREN 
		{ 
			
			symbol_info *func_sym = new symbol_info($2->get_name(), "ID");
			func_sym->set_symbol_type("Function Definition");
			func_sym->set_return_type($1->get_name());
			
			vector<pair<string, string>> params = $5->get_parameters();
			
			for (auto &p : params)
			{
				func_sym->add_parameter(p.first, p.second);
			}
			
			symbol_info *existing = st->lookup($2);
			if (existing != NULL) {
				print_error("Multiple declaration of function " + $2->get_name());
			} else {
				st->insert(func_sym);
			}

			pending_params = params;
		} 
		compound_statement
		{   
		
			outlog<<"At line no: "<<lines<<" func_definition : type_specifier ID LPAREN parameter_list RPAREN compound_statement "<<endl<<endl;
			outlog<<$1->get_name()<<" "<<$2->get_name()<<"("+$5->get_name()+")\n"<<$8->get_name()<<endl<<endl;
			
			$$ = new symbol_info($1->get_name()+" "+$2->get_name()+"("+$5->get_name()+")\n"+$8->get_name(),"func_def"); 
		}
		| type_specifier ID LPAREN RPAREN 
                { 
                  
                    symbol_info *func_sym = new symbol_info($2->get_name(), "ID");
                    func_sym->set_symbol_type("Function Definition");
                    func_sym->set_return_type($1->get_name());
					if (!st->insert(func_sym))
					{
						delete func_sym;
					}

                    pending_params.clear();   // no params
                } 
                compound_statement
		{
			outlog<<"At line no: "<<lines<<" func_definition : type_specifier ID LPAREN RPAREN compound_statement "<<endl<<endl;
			outlog<<$1->get_name()<<" "<<$2->get_name()<<"()\n"<<$6->get_name()<<endl<<endl;
			
			$$ = new symbol_info($1->get_name()+" "+$2->get_name()+"()\n"+$6->get_name(),"func_def");	
		}
 		;

parameter_list : parameter_list COMMA type_specifier ID
		{ //new block
			outlog<<"At line no: "<<lines<<" parameter_list : parameter_list COMMA type_specifier ID "<<endl<<endl;
			outlog<<$1->get_name()<<","<<$3->get_name()<<" "<<$4->get_name()<<endl<<endl;
					
			$$ = new symbol_info($1->get_name()+","+$3->get_name()+" "+$4->get_name(),"param_list");
			
			for (auto& p : $1->get_parameters()) {
				$$->add_parameter(p.first, p.second);
				// New
				if (p.first == $4->get_name()) {
					print_error("Multiple declaration of variable " + p.first + " in parameter of " + curr_func_name);
				}
			}
			$$->add_parameter($4->get_name(), $3->get_name());
		}
		| parameter_list COMMA type_specifier
		{
			outlog<<"At line no: "<<lines<<" parameter_list : parameter_list COMMA type_specifier "<<endl<<endl;
			outlog<<$1->get_name()<<","<<$3->get_name()<<endl<<endl;

			$$ = new symbol_info($1->get_name()+","+$3->get_name(),"param_list");
			for (auto& p : $1->get_parameters()) $$->add_parameter(p.first, p.second);
			$$->add_parameter("", $3->get_name());
		}
 		| type_specifier ID
 		{
			outlog<<"At line no: "<<lines<<" parameter_list : type_specifier ID "<<endl<<endl;
			outlog<<$1->get_name()<<" "<<$2->get_name()<<endl<<endl;
			
			$$ = new symbol_info($1->get_name()+" "+$2->get_name(),"param_list");
            $$->add_parameter($2->get_name(), $1->get_name());
		}
		| type_specifier
		{
			outlog<<"At line no: "<<lines<<" parameter_list : type_specifier "<<endl<<endl;
			outlog<<$1->get_name()<<endl<<endl;

			$$ = new symbol_info($1->get_name(),"param_list");
			$$->add_parameter("", $1->get_name());
		}
 		;

compound_statement : LCURL 
                   { 
                       st->enter_scope();   

                 
                       if (!pending_params.empty())
                       {
                           for (auto &p : pending_params)
                           {
							   if (!p.first.empty())
							   {
								   symbol_info *ps = new symbol_info(p.first, "ID");
								   ps->set_symbol_type("Variable");
								   ps->set_return_type(p.second);
								   if (!st->insert(ps))
								   {
									   delete ps;
								   }
							   }
                           }
                           pending_params.clear();
                       }
                   } 
                   statements RCURL
			{ 
 		    	outlog<<"At line no: "<<lines<<" compound_statement : LCURL statements RCURL "<<endl<<endl;
				outlog<<"{\n"+$3->get_name()+"\n}"<<endl<<endl;
				
				$$ = new symbol_info("{\n"+$3->get_name()+"\n}","comp_stmnt");
				
                st->print_all_scopes(outlog);   
                st->exit_scope();               
 		    }
 		    | LCURL 
                   { 
                       st->enter_scope();
                       if (!pending_params.empty())
                       {
                           for (auto &p : pending_params)
                           {
							   if (!p.first.empty())
							   {
								   symbol_info *ps = new symbol_info(p.first, "ID");
								   ps->set_symbol_type("Variable");
								   ps->set_return_type(p.second);
								   if (!st->insert(ps))
								   {
									   delete ps;
								   }
							   }
                           }
                           pending_params.clear();
                       }
                   } 
                   RCURL
 		    { 
 		    	outlog<<"At line no: "<<lines<<" compound_statement : LCURL RCURL "<<endl<<endl;
				outlog<<"{\n}"<<endl<<endl;
				
				$$ = new symbol_info("{\n}","comp_stmnt");
				
                st->print_all_scopes(outlog);
                st->exit_scope();
 		    }
 		    ;
//new var_declaration 
var_declaration : type_specifier declaration_list SEMICOLON
{
    outlog<<"At line no: "<<lines<<" var_declaration : type_specifier declaration_list SEMICOLON "<<endl<<endl;
    outlog<<$1->get_name()<<" "<<$2->get_name()<<";"<<endl<<endl;
    
    $$ = new symbol_info($1->get_name()+" "+$2->get_name()+";","var_dec");
    
    // NEW CHECKS:
    if (curr_type == "void") {
		print_error("variable type can not be void ");
		for (auto& v : decl_vars) {
            symbol_info *vsym = new symbol_info(v.first, "ID");
            vsym->set_symbol_type("Variable");
            vsym->set_data_type("error"); 
            vsym->set_return_type("error");
			if (!st->insert(vsym))
			{
				print_error("Multiple declaration of variable " + v.first);
				delete vsym;
			}
        }
    } 
    else {
		// MODIFIED: 
        for (auto& v : decl_vars)
        {
            symbol_info *vsym = new symbol_info(v.first, "ID");
            vsym->set_symbol_type( (v.second == -1) ? "Variable" : "Array" );
            
            // Set the new data_type attribute we added to symbol_info.h!
            vsym->set_data_type(curr_type); 
            vsym->set_return_type(curr_type); 
            
            if (v.second != -1) vsym->set_array_size(v.second);
            
            if (!st->insert(vsym))
            {
                print_error("Multiple declaration of variable " + v.first);
                delete vsym;
            }
        }
    }
    decl_vars.clear();
}
;

// type_specifier 
type_specifier : INT
		{
			curr_type = "int";   
			outlog<<"At line no: "<<lines<<" type_specifier : INT "<<endl<<endl;
			outlog<<"int"<<endl<<endl;
			
			$$ = new symbol_info("int","type");
	    }
 		| FLOAT
 		{
			curr_type = "float";
			outlog<<"At line no: "<<lines<<" type_specifier : FLOAT "<<endl<<endl;
			outlog<<"float"<<endl<<endl;
			
			$$ = new symbol_info("float","type");
	    }
 		| VOID
 		{
			curr_type = "void";
			outlog<<"At line no: "<<lines<<" type_specifier : VOID "<<endl<<endl;
			outlog<<"void"<<endl<<endl;
			
			$$ = new symbol_info("void","type");
	    }
 		;




// declaration_list (MODIFIED)
declaration_list : declaration_list COMMA ID
		  {
 		  	outlog<<"At line no: "<<lines<<" declaration_list : declaration_list COMMA ID "<<endl<<endl;
 		  	outlog<<$1->get_name()+","<<$3->get_name()<<endl<<endl;

			$$ = new symbol_info($1->get_name()+","+$3->get_name(),"decl_list");

            decl_vars.push_back( {$3->get_name(), -1} );
 		  }
 		  | declaration_list COMMA ID LTHIRD CONST_INT RTHIRD
 		  {
 		  	outlog<<"At line no: "<<lines<<" declaration_list : declaration_list COMMA ID LTHIRD CONST_INT RTHIRD "<<endl<<endl;
 		  	outlog<<$1->get_name()+","<<$3->get_name()<<"["<<$5->get_name()<<"]"<<endl<<endl;

			$$ = new symbol_info($1->get_name()+","+$3->get_name()+"["+$5->get_name()+"]","decl_list");

            decl_vars.push_back( {$3->get_name(), stoi($5->get_name())} );
 		  }
 		  |ID
 		  {
 		  	outlog<<"At line no: "<<lines<<" declaration_list : ID "<<endl<<endl;
			outlog<<$1->get_name()<<endl<<endl;

			$$ = new symbol_info($1->get_name(),"decl_list");

            decl_vars.push_back( {$1->get_name(), -1} );
 		  }
 		  | ID LTHIRD CONST_INT RTHIRD
 		  {
 		  	outlog<<"At line no: "<<lines<<" declaration_list : ID LTHIRD CONST_INT RTHIRD "<<endl<<endl;
			outlog<<$1->get_name()<<"["<<$3->get_name()<<"]"<<endl<<endl;

			$$ = new symbol_info($1->get_name()+"["+$3->get_name()+"]","decl_list");

            decl_vars.push_back( {$1->get_name(), stoi($3->get_name())} );
 		  }
 		  ;


statements : statement
	   {
	    	outlog<<"At line no: "<<lines<<" statements : statement "<<endl<<endl;
			outlog<<$1->get_name()<<endl<<endl;
			
			$$ = new symbol_info($1->get_name(),"stmnts");
	   }
	   | statements statement
	   {
	    	outlog<<"At line no: "<<lines<<" statements : statements statement "<<endl<<endl;
			outlog<<$1->get_name()<<"\n"<<$2->get_name()<<endl<<endl;
			
			$$ = new symbol_info($1->get_name()+"\n"+$2->get_name(),"stmnts");
	   }
	   ;
	   
statement : var_declaration
	  {
	    	outlog<<"At line no: "<<lines<<" statement : var_declaration "<<endl<<endl;
			outlog<<$1->get_name()<<endl<<endl;
			
			$$ = new symbol_info($1->get_name(),"stmnt");
	  }
	  | func_definition
	  {
	  		outlog<<"At line no: "<<lines<<" statement : func_definition "<<endl<<endl;
            outlog<<$1->get_name()<<endl<<endl;

            $$ = new symbol_info($1->get_name(),"stmnt");
	  		
	  }
	  | expression_statement
	  {
	    	outlog<<"At line no: "<<lines<<" statement : expression_statement "<<endl<<endl;
			outlog<<$1->get_name()<<endl<<endl;
			
			$$ = new symbol_info($1->get_name(),"stmnt");
	  }
	  | compound_statement
	  {
	    	outlog<<"At line no: "<<lines<<" statement : compound_statement "<<endl<<endl;
			outlog<<$1->get_name()<<endl<<endl;
			
			$$ = new symbol_info($1->get_name(),"stmnt");
	  }
	  | FOR LPAREN expression_statement expression_statement expression RPAREN statement
	  {
	    	outlog<<"At line no: "<<lines<<" statement : FOR LPAREN expression_statement expression_statement expression RPAREN statement "<<endl<<endl;
			outlog<<"for("<<$3->get_name()<<$4->get_name()<<$5->get_name()<<")\n"<<$7->get_name()<<endl<<endl;
			
			$$ = new symbol_info("for("+$3->get_name()+$4->get_name()+$5->get_name()+")\n"+$7->get_name(),"stmnt");
	  }
	  | IF LPAREN expression RPAREN statement %prec LOWER_THAN_ELSE
	  {
	    	outlog<<"At line no: "<<lines<<" statement : IF LPAREN expression RPAREN statement "<<endl<<endl;
			outlog<<"if("<<$3->get_name()<<")\n"<<$5->get_name()<<endl<<endl;
			
			$$ = new symbol_info("if("+$3->get_name()+")\n"+$5->get_name(),"stmnt");
	  }
	  | IF LPAREN expression RPAREN statement ELSE statement
	  {
	    	outlog<<"At line no: "<<lines<<" statement : IF LPAREN expression RPAREN statement ELSE statement "<<endl<<endl;
			outlog<<"if("<<$3->get_name()<<")\n"<<$5->get_name()<<"\nelse\n"<<$7->get_name()<<endl<<endl;
			
			$$ = new symbol_info("if("+$3->get_name()+")\n"+$5->get_name()+"\nelse\n"+$7->get_name(),"stmnt");
	  }
	  | WHILE LPAREN expression RPAREN statement
	  {
	    	outlog<<"At line no: "<<lines<<" statement : WHILE LPAREN expression RPAREN statement "<<endl<<endl;
			outlog<<"while("<<$3->get_name()<<")\n"<<$5->get_name()<<endl<<endl;
			
			$$ = new symbol_info("while("+$3->get_name()+")\n"+$5->get_name(),"stmnt");
	  }
	  | PRINTLN LPAREN ID RPAREN SEMICOLON
	  { //modified block
	  		
			outlog<<"At line no: "<<lines<<" statement : PRINTLN LPAREN ID RPAREN SEMICOLON "<<endl<<endl;
			outlog<<"printf("<<$3->get_name()<<");"<<endl<<endl; 
			
			$$ = new symbol_info("printf("+$3->get_name()+");","stmnt");
			symbol_info *sym = st->lookup($3);
			// NEW CHECK: 
			if(sym == NULL) {
				print_error("Undeclared variable " + $3->get_name());
			}
			
		
	  }
	  | RETURN expression SEMICOLON
	  {
	    	outlog<<"At line no: "<<lines<<" statement : RETURN expression SEMICOLON "<<endl<<endl;
			outlog<<"return "<<$2->get_name()<<";"<<endl<<endl;
			
			$$ = new symbol_info("return "+$2->get_name()+";","stmnt");
	  }
	  ;
	  
expression_statement : SEMICOLON
			{
				outlog<<"At line no: "<<lines<<" expression_statement : SEMICOLON "<<endl<<endl;
				outlog<<";"<<endl<<endl;
				
				$$ = new symbol_info(";","expr_stmt");
	        }			
			| expression SEMICOLON 
			{
				outlog<<"At line no: "<<lines<<" expression_statement : expression SEMICOLON "<<endl<<endl;
				outlog<<$1->get_name()<<";"<<endl<<endl;
				
				$$ = new symbol_info($1->get_name()+";","expr_stmt");
	        }
			;
//new modified block
variable : ID
{
   outlog<<"At line no: "<<lines<<" variable : ID "<<endl<<endl;
    outlog<<$1->get_name()<<endl<<endl;
            
    $$ = new symbol_info($1->get_name(),"var");
    
    symbol_info *sym = st->lookup($1);
    if(sym == NULL) {
        print_error("Undeclared variable " + $1->get_name());
        $$->set_data_type("error"); 
    } else {
        if(sym->get_symbol_type() == "Array") {
            print_error("variable is of array type : " + sym->get_name());
            $$->set_data_type("error"); 
        } else {
            $$->set_data_type(sym->get_data_type());
        }
    }
}
| ID LTHIRD expression RTHIRD
{
    outlog<<"At line no: "<<lines<<" variable : ID LTHIRD expression RTHIRD "<<endl<<endl;
    outlog<<$1->get_name()<<"["<<$3->get_name()<<"]"<<endl<<endl;
    
    $$ = new symbol_info($1->get_name()+"["+$3->get_name()+"]","var");
    
    // NEW  CHECKS:
    symbol_info *sym = st->lookup($1);
    if(sym == NULL) {
        print_error("Undeclared variable " + $1->get_name());
        $$->set_data_type("error");
    } else {
        if(sym->get_symbol_type() != "Array") {
            print_error("variable is not of array type : " + sym->get_name());
        }
        $$->set_data_type(sym->get_data_type()); 
    }
    
    if($3->get_data_type() != "int") {
        print_error("array index is not of integer type : " + $1->get_name());
    }
}
;
	 
expression : logic_expression
	   {
	    	outlog<<"At line no: "<<lines<<" expression : logic_expression "<<endl<<endl;
			outlog<<$1->get_name()<<endl<<endl;
			
			$$ = new symbol_info($1->get_name(),"expr");
			$$->set_data_type($1->get_data_type());
	   }
	   | variable ASSIGNOP logic_expression 	
	   { //new
			outlog<<"At line no: "<<lines<<" expression : variable ASSIGNOP logic_expression "<<endl<<endl;
			outlog<<$1->get_name()<<"="<<$3->get_name()<<endl<<endl;
					
			$$ = new symbol_info($1->get_name()+"="+$3->get_name(),"expr");
			
			// Assignment compatibility checks
			if($1->get_data_type() == "error" || $3->get_data_type() == "error") {
				$$->set_data_type("error");
			}
			else if($3->get_data_type() == "void") {
				print_error("operation on void type ");
				$$->set_data_type("error");
			}
			else if($1->get_data_type() == "int" && $3->get_data_type() == "float") {
				print_error("Warning: Assignment of float value into variable of integer type ");
				$$->set_data_type($1->get_data_type());
			}
			else if($1->get_data_type() != $3->get_data_type() && !($1->get_data_type() == "float" && $3->get_data_type() == "int")) {
				print_error("Type mismatch in assignment");
				$$->set_data_type("error");
			}
			else {
				$$->set_data_type($1->get_data_type());
			}
	   }
	   ;
			
logic_expression : rel_expression
	     {
	    	outlog<<"At line no: "<<lines<<" logic_expression : rel_expression "<<endl<<endl;
			outlog<<$1->get_name()<<endl<<endl;
			
			$$ = new symbol_info($1->get_name(),"lgc_expr");
			$$->set_data_type($1->get_data_type()); //new
	     }	
		 | rel_expression LOGICOP rel_expression 
		 {
	    	outlog<<"At line no: "<<lines<<" logic_expression : rel_expression LOGICOP rel_expression "<<endl<<endl;
			outlog<<$1->get_name()<<$2->get_name()<<$3->get_name()<<endl<<endl;
			
			$$ = new symbol_info($1->get_name()+$2->get_name()+$3->get_name(),"lgc_expr");
			if($1->get_data_type() == "error" || $3->get_data_type() == "error") {
				$$->set_data_type("error");
			}
			else if($1->get_data_type() == "void" || $3->get_data_type() == "void") {
				print_error("Void function used in expression");
				$$->set_data_type("error");
			}
			else {
				$$->set_data_type("int");
			}
			
	     }	
		 ;
			
rel_expression	: simple_expression
		{
	    	outlog<<"At line no: "<<lines<<" rel_expression : simple_expression "<<endl<<endl;
			outlog<<$1->get_name()<<endl<<endl;
			
			$$ = new symbol_info($1->get_name(),"rel_expr");
			$$->set_data_type($1->get_data_type()); //new
	    }
		| simple_expression RELOP simple_expression
		{
	    	outlog<<"At line no: "<<lines<<" rel_expression : simple_expression RELOP simple_expression "<<endl<<endl;
			outlog<<$1->get_name()<<$2->get_name()<<$3->get_name()<<endl<<endl;
			
			$$ = new symbol_info($1->get_name()+$2->get_name()+$3->get_name(),"rel_expr");
			if($1->get_data_type() == "error" || $3->get_data_type() == "error") {
				$$->set_data_type("error");
			}
			else if($1->get_data_type() == "void" || $3->get_data_type() == "void") {
				print_error("Void function used in expression");
				$$->set_data_type("error");
			}
			else {
				$$->set_data_type("int");
			}
	    }
		;
				
simple_expression : term
          {
	    	outlog<<"At line no: "<<lines<<" simple_expression : term "<<endl<<endl;
			outlog<<$1->get_name()<<endl<<endl;
			
			$$ = new symbol_info($1->get_name(),"simp_expr");
			$$->set_data_type($1->get_data_type()); //new
			
	      }
		  | simple_expression ADDOP term 
		  {
	    	outlog<<"At line no: "<<lines<<" simple_expression : simple_expression ADDOP term "<<endl<<endl;
			outlog<<$1->get_name()<<$2->get_name()<<$3->get_name()<<endl<<endl;
			
			$$ = new symbol_info($1->get_name()+$2->get_name()+$3->get_name(),"simp_expr");
			if($1->get_data_type() == "error" || $3->get_data_type() == "error") {
				$$->set_data_type("error");
			}
			else if($1->get_data_type() == "void" || $3->get_data_type() == "void") {
				print_error("Void function used in expression");
				$$->set_data_type("error");
			}
			else if($1->get_data_type() == "float" || $3->get_data_type() == "float") {
				$$->set_data_type("float");
			}
			else {
				$$->set_data_type("int");
			}
	      }
		  ;
					
term :	unary_expression //term can be void because of un_expr->factor
     {
	    	outlog<<"At line no: "<<lines<<" term : unary_expression "<<endl<<endl;
			outlog<<$1->get_name()<<endl<<endl;
			
			$$ = new symbol_info($1->get_name(),"term");
			$$->set_data_type($1->get_data_type()); //new
			
	 }
     |  term MULOP unary_expression
     { //new modified block
			outlog<<"At line no: "<<lines<<" term : term MULOP unary_expression "<<endl<<endl;
			outlog<<$1->get_name()<<$2->get_name()<<$3->get_name()<<endl<<endl;
					
			$$ = new symbol_info($1->get_name()+$2->get_name()+$3->get_name(),"term");
			
			// NEW SEMANTIC CHECKS:
			if($1->get_data_type() == "error" || $3->get_data_type() == "error") {
				$$->set_data_type("error");
			}
			else if($1->get_data_type() == "void" || $3->get_data_type() == "void") {
				print_error("operation on void type ");
				$$->set_data_type("error");
			} 
			else if($2->get_name() == "%") {
				if(is_zero_literal($3->get_name())) {
					print_error("Modulus by 0 ");
				}
				if($1->get_data_type() != "int" || $3->get_data_type() != "int") {
					print_error("Modulus operator on non integer type ");
				}
				$$->set_data_type("int");
			} 
			else if ($2->get_name() == "/") {
				if(is_zero_literal($3->get_name())) {
					print_error("Division by 0");
				}
				// If either side is a float, the result is a float
				if($1->get_data_type() == "float" || $3->get_data_type() == "float") {
					$$->set_data_type("float");
				} else {
					$$->set_data_type("int");
				}
			} 
			else { // This is for Multiplication
				if($1->get_data_type() == "float" || $3->get_data_type() == "float") {
					$$->set_data_type("float");
				} else {
					$$->set_data_type("int");
				}
			}
		}
     ;

unary_expression : ADDOP unary_expression  
		 {
	    	outlog<<"At line no: "<<lines<<" unary_expression : ADDOP unary_expression "<<endl<<endl;
			outlog<<$1->get_name()<<$2->get_name()<<endl<<endl;
			
			$$ = new symbol_info($1->get_name()+$2->get_name(),"un_expr");
			if($2->get_data_type() == "error") {
				$$->set_data_type("error");
			}
			else if($2->get_data_type() == "void") {
				print_error("Void function used in expression");
				$$->set_data_type("error");
			}
			else {
				$$->set_data_type($2->get_data_type());
			}
	     }
		 | NOT unary_expression 
		 {
	    	outlog<<"At line no: "<<lines<<" unary_expression : NOT unary_expression "<<endl<<endl;
			outlog<<"!"<<$2->get_name()<<endl<<endl;
			
			$$ = new symbol_info("!"+$2->get_name(),"un_expr");
			if($2->get_data_type() == "error") {
				$$->set_data_type("error");
			}
			else if($2->get_data_type() == "void") {
				print_error("Void function used in expression");
				$$->set_data_type("error");
			}
			else {
				$$->set_data_type("int");
			}
	     }
		 | factor 
		 {
	    	outlog<<"At line no: "<<lines<<" unary_expression : factor "<<endl<<endl;
			outlog<<$1->get_name()<<endl<<endl;
			
			$$ = new symbol_info($1->get_name(),"un_expr");
			$$->set_data_type($1->get_data_type()); //new
	     }
		 ;
	
factor	: variable
    {
	    outlog<<"At line no: "<<lines<<" factor : variable "<<endl<<endl;
		outlog<<$1->get_name()<<endl<<endl;
			
		$$ = new symbol_info($1->get_name(),"fctr");
		$$->set_data_type($1->get_data_type()); //new line
	}
	| ID LPAREN argument_list RPAREN
	{
		outlog<<"At line no: "<<lines<<" factor : ID LPAREN argument_list RPAREN "<<endl<<endl;
		outlog<<$1->get_name()<<"("<<$3->get_name()<<")"<<endl<<endl;
		
		$$ = new symbol_info($1->get_name()+"("+$3->get_name()+")","fctr");
		
		// NEW SEMANTIC CHECKS:
		symbol_info *func = st->lookup($1);
		if (func == NULL) {
			print_error("Undeclared function: " + $1->get_name());
			$$->set_data_type("error"); 
		} 
		else if (func->get_symbol_type() != "Function Definition") {
			print_error("Undeclared function: " + $1->get_name());
			$$->set_data_type("error");
		} 
		else {
			// Pass the return type of the function up the tree
			$$->set_data_type(func->get_return_type());
			
			// Parameter checking
			vector<pair<string, string>> expected_params = func->get_parameters();
			vector<pair<string, string>> passed_args = $3->get_parameters(); 
			
			if (expected_params.size() != passed_args.size()) {
				print_error("Inconsistencies in number of arguments in function call: " + $1->get_name());
			} else {
				for (size_t i = 0; i < expected_params.size(); i++) {
					if (expected_params[i].second != passed_args[i].second && passed_args[i].second != "error") {
                    print_error("argument " + to_string(i + 1) + " type mismatch in function call: " + $1->get_name());
                    }
				}
			}
		}

	}
	| LPAREN expression RPAREN
	{
	   	outlog<<"At line no: "<<lines<<" factor : LPAREN expression RPAREN "<<endl<<endl;
		outlog<<"("<<$2->get_name()<<")"<<endl<<endl;
		
		$$ = new symbol_info("("+$2->get_name()+")","fctr");
		$$->set_data_type($2->get_data_type());
	}
	| CONST_INT 
	{
	    outlog<<"At line no: "<<lines<<" factor : CONST_INT "<<endl<<endl;
		outlog<<$1->get_name()<<endl<<endl;
			
		$$ = new symbol_info($1->get_name(),"fctr");
		$$->set_data_type("int"); //new
	}
	| CONST_FLOAT
	{
	    outlog<<"At line no: "<<lines<<" factor : CONST_FLOAT "<<endl<<endl;
		outlog<<$1->get_name()<<endl<<endl;
			
		$$ = new symbol_info($1->get_name(),"fctr");
		$$->set_data_type("float"); //new
	}
	| variable INCOP 
	{
	    outlog<<"At line no: "<<lines<<" factor : variable INCOP "<<endl<<endl;
		outlog<<$1->get_name()<<"++"<<endl<<endl;
			
		$$ = new symbol_info($1->get_name()+"++","fctr");
		$$->set_data_type($1->get_data_type());
	}
	| variable DECOP
	{
	    outlog<<"At line no: "<<lines<<" factor : variable DECOP "<<endl<<endl;
		outlog<<$1->get_name()<<"--"<<endl<<endl;
			
		$$ = new symbol_info($1->get_name()+"--","fctr");
		$$->set_data_type($1->get_data_type());
	}
	;
	
argument_list : arguments
			  {
					outlog<<"At line no: "<<lines<<" argument_list : arguments "<<endl<<endl;
					outlog<<$1->get_name()<<endl<<endl;
						
					$$ = new symbol_info($1->get_name(),"arg_list");
					//new
					for(auto& p : $1->get_parameters()) {
        				$$->add_parameter(p.first, p.second);
    				}
			  }
			  |
			  {
					outlog<<"At line no: "<<lines<<" argument_list :  "<<endl<<endl;
					outlog<<""<<endl<<endl;
						
					$$ = new symbol_info("","arg_list");
			  }
			  ;
	
arguments : arguments COMMA logic_expression
		  {
				outlog<<"At line no: "<<lines<<" arguments : arguments COMMA logic_expression "<<endl<<endl;
				outlog<<$1->get_name()<<","<<$3->get_name()<<endl<<endl;
						
				$$ = new symbol_info($1->get_name()+","+$3->get_name(),"arg");
				//new
				for(auto& p : $1->get_parameters()) {
					$$->add_parameter(p.first, p.second);
				}
				$$->add_parameter("", $3->get_data_type());
		  }
	      | logic_expression
	      {
				outlog<<"At line no: "<<lines<<" arguments : logic_expression "<<endl<<endl;
				outlog<<$1->get_name()<<endl<<endl;
						
				$$ = new symbol_info($1->get_name(),"arg");
				// new
				$$->add_parameter("", $1->get_data_type());
		  }
	      ;

%%

int main(int argc, char *argv[])
{
    if(argc != 2) 
    {
        cout<<"Please input file name"<<endl;
        return 0;
    }
    yyin = fopen(argv[1], "r");
    
    // Open the log file
    outlog.open("a3_log.txt", ios::trunc);
    
    // NEW: Open the error file
    errorlog.open("a3_error.txt", ios::trunc);
    
    if(yyin == NULL)
    {
        cout<<"Couldn't open file"<<endl;
        return 0;
    }

    st = new symbol_table(10);   

    yyparse();
    
    // Print total lines and errors to the log file
    outlog<<endl<<"Total lines: "<<lines<<endl;
    outlog<<"Total errors: "<<errors<<endl;
    
    // NEW: Print total errors to the error file
    errorlog<<"Total errors: "<<errors<<endl;
    
    // Close all streams
    outlog.close();
    errorlog.close(); // NEW
    
    fclose(yyin);
    
    return 0;
}
